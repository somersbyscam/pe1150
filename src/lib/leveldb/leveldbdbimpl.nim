import api
import statushelpers

const
  kNumNonTableCacheFiles = 10
  kL0SlowdownWritesTrigger = 16
  kL0StopWritesTrigger = 64

proc bgWorkEntry(db: pointer) {.nimcall, raises: [].} =
  LeveldbDBImpl.bgWork(db)

proc cleanupIteratorStateCb(arg1: pointer, arg2: pointer) {.nimcall, raises: [].} =
  Leveldb.cleanupIteratorState(arg1, arg2)

proc userComparator(self: LeveldbDBImpl): LeveldbComparator {.inline.} =
  self.internalComparator.userComparator

proc addStats(dst: var LeveldbDBImplCompactionStats, c: LeveldbDBImplCompactionStats) =
  dst.micros += c.micros
  dst.bytesRead += c.bytesRead
  dst.bytesWritten += c.bytesWritten

proc sanitizeOptions(T: typedesc[Leveldb], dbname: string, icmp: LeveldbInternalKeyComparator, ipolicy: LeveldbInternalFilterPolicy, src: LeveldbOptions): LeveldbOptions {.impl: "leveldbdbimpl_sanitizeOptions".} =
  result = src
  result.comparator = icmp
  result.filterPolicy = if src.filterPolicy != nil: LeveldbFilterPolicy(ipolicy) else: nil

  if result.maxOpenFiles > 50000: result.maxOpenFiles = 50000
  if result.maxOpenFiles < 64 + kNumNonTableCacheFiles: result.maxOpenFiles = 64 + kNumNonTableCacheFiles
  if cast[int32](result.writeBufferSize) > (1 shl 30): result.writeBufferSize = 1 shl 30
  if cast[int32](result.writeBufferSize) < (64 shl 10): result.writeBufferSize = 64 shl 10
  if cast[int32](result.blockSize) > (4 shl 20): result.blockSize = 4 shl 20
  if cast[int32](result.blockSize) < (1 shl 10): result.blockSize = 1 shl 10
  if result.infoLog == nil:

    discard src.env.createDir(dbname)
    discard src.env.renameFile(Leveldb.infoLogFileName(dbname), Leveldb.oldInfoLogFileName(dbname))
    let s = src.env.newLogger(Leveldb.infoLogFileName(dbname), addr result.infoLog)
    if not s.ok:

      result.infoLog = nil
  if result.blockCache == nil:
    result.blockCache = Leveldb.newLRUCache(8 shl 20)

proc construct(self: LeveldbDBImpl, rawOptions: LeveldbOptions, dbname: string) {.impl: "leveldbdbimpl_construct".} =
  self.env = rawOptions.env
  self.internalComparator = LeveldbInternalKeyComparator(userComparator: rawOptions.comparator)
  self.internalFilterPolicy = LeveldbInternalFilterPolicy(userPolicy: rawOptions.filterPolicy)
  self.options = Leveldb.sanitizeOptions(dbname, self.internalComparator, self.internalFilterPolicy, rawOptions)
  self.ownsInfoLog = self.options.infoLog != rawOptions.infoLog
  self.ownsCache = self.options.blockCache != rawOptions.blockCache
  self.dbname = dbname
  self.dbLock = nil
  construct(self.mutex)
  self.shuttingDown = nil
  construct(self.bgCv, addr self.mutex)
  self.mem = nil
  self.imm = nil
  self.logfile = nil
  self.logfileNumber = 0
  self.log = nil
  self.seed = 0
  self.tmpBatch = ldbNew(LeveldbWriteBatch)
  construct(self.tmpBatch[])

  self.snapshots = LeveldbSnapshotImpl()
  self.snapshots.prev = self.snapshots
  self.snapshots.next = self.snapshots
  self.bgCompactionScheduled = false
  self.suspendingCompaction = nil
  self.manualCompaction = nil
  self.hasImm = nil

  let tableCacheSize = self.options.maxOpenFiles - kNumNonTableCacheFiles
  self.tableCache = ldbNew(LeveldbTableCache)
  construct(self.tableCache[], self.dbname, addr self.options, tableCacheSize)
  self.versions = ldbNew(LeveldbVersionSet)
  construct(self.versions[], self.dbname, addr self.options, self.tableCache, self.internalComparator)

proc destruct(self: LeveldbDBImpl) {.impl: "leveldbdbimpl_destruct".} =
  self.mutex.lock()
  self.suspendingCompaction = nil
  self.shuttingDown = cast[pointer](self)
  while self.bgCompactionScheduled:
    self.bgCv.wait()
  self.mutex.unlock()
  if self.dbLock != nil:
    discard self.env.unlockFile(self.dbLock)
  if self.versions != nil:
    destruct(self.versions[])
    ldbDelete(self.versions)
    self.versions = nil
  if self.mem != nil: memUnref(self.mem)
  if self.imm != nil: memUnref(self.imm)
  if self.tmpBatch != nil:
    destruct(self.tmpBatch[])
    ldbDelete(self.tmpBatch)
    self.tmpBatch = nil
  if self.log != nil:
    destruct(self.log[])
    ldbDelete(self.log)
    self.log = nil
  if self.logfile != nil:
    self.logfile.destruct()
  if self.tableCache != nil:
    destruct(self.tableCache[])
    ldbDelete(self.tableCache)
    self.tableCache = nil
  if self.ownsInfoLog and self.options.infoLog != nil:
    self.options.infoLog.destruct()
  if self.ownsCache and self.options.blockCache != nil:
    self.options.blockCache.destruct()

  self.snapshots.prev = nil
  self.snapshots.next = nil
  destruct(self.bgCv)
  destruct(self.mutex)

proc newDB(self: LeveldbDBImpl): LevelDbStatus {.impl: "leveldbdbimpl_newDB".} =
  var newDb: LeveldbVersionEdit
  newDb.clear()
  newDb.hasComparator = true
  newDb.comparator = $self.userComparator().name()
  newDb.hasLogNumber = true
  newDb.logNumber = 0
  newDb.hasNextFileNumber = true
  newDb.nextFileNumber = 2
  newDb.hasLastSequence = true
  newDb.lastSequence = 0
  let manifest = Leveldb.descriptorFileName(self.dbname, 1)
  var file: LeveldbWritableFile
  var s = self.env.newWritableFile(manifest, addr file)
  if not s.ok:
    destruct(newDb)
    return s
  block:
    var log: LeveldbLogWriter
    construct(log, file)
    var record = ""
    newDb.encodeTo(addr record)
    s = log.addRecord(ldbSlice(record))
    if s.ok:
      s = file.close()
    destruct(log)
  if file != nil:
    file.destruct()
  if s.ok:

    s = Leveldb.setCurrentFile(self.env, self.dbname, 1)
  else:
    discard self.env.deleteFile(manifest)
  destruct(newDb)
  s

proc maybeIgnoreError(self: LeveldbDBImpl, s: ptr LevelDbStatus) {.impl: "leveldbdbimpl_maybeIgnoreError".} =
  if s[].ok or self.options.paranoidChecks:
    discard
  else:
    Leveldb.log(self.options.infoLog, "Ignoring error %s", [fmtArg(s[].toString())])
    s[] = LevelDbStatus()

proc deleteObsoleteFiles(self: LeveldbDBImpl) {.impl: "leveldbdbimpl_deleteObsoleteFiles".} =
  if not self.bgError.ok:

    return

  var live = self.pendingOutputs
  self.versions[].addLiveFiles(addr live)
  var filenames: seq[string]
  discard self.env.getChildren(self.dbname, addr filenames)
  var number: uint64
  var fileType: LeveldbFileType
  for i in 0 ..< filenames.len:
    if isTrue(Leveldb.parseFileName(filenames[i], addr number, addr fileType)):
      var keep = true
      case int32(fileType)
      of 0:
        keep = number >= self.versions.logNumber or number == self.versions.prevLogNumber
      of 3:

        keep = number >= self.versions.manifestFileNumber
      of 2:
        keep = number in live
      of 5:

        keep = number in live
      else:
        keep = true
      if not keep:
        if int32(fileType) == 2:
          self.tableCache[].evict(number)
        Leveldb.log(self.options.infoLog, "Delete type=%d #%lld\n", [fmtArg(int32(fileType)), fmtArg(number)])
        discard self.env.deleteFile(self.dbname & "/" & filenames[i])

proc recover(self: LeveldbDBImpl, edit: ptr LeveldbVersionEdit, saveManifest: ptr bool): LevelDbStatus {.impl: "leveldbdbimpl_recover".} =
  discard self.env.createDir(self.dbname)
  var s = self.env.lockFile(Leveldb.lockFileName(self.dbname), addr self.dbLock)
  if not s.ok:
    return s
  if not self.env.fileExists(Leveldb.currentFileName(self.dbname)):
    if self.options.createIfMissing:
      s = self.newDB()
      if not s.ok:
        return s
    else:
      return statusInvalidArgument(self.dbname, "does not exist (create_if_missing is false)")
  else:
    if self.options.errorIfExists:
      return statusInvalidArgument(self.dbname, "exists (error_if_exists is true)")
  s = self.versions[].recover(saveManifest)
  if not s.ok:
    return s
  var maxSequence = 0'u64

  let minLog = self.versions.logNumber
  let prevLog = self.versions.prevLogNumber
  var filenames: seq[string]
  s = self.env.getChildren(self.dbname, addr filenames)
  if not s.ok:
    return s
  var expected: SortedSet[uint64]
  self.versions[].addLiveFiles(addr expected)
  var number: uint64
  var fileType: LeveldbFileType
  var logs: seq[uint64]
  for i in 0 ..< filenames.len:
    if isTrue(Leveldb.parseFileName(filenames[i], addr number, addr fileType)):
      expected.excl(number)
      if int32(fileType) == 0 and (number >= minLog or number == prevLog):
        logs.add number
  if expected.len != 0:
    var buf = Util.format("%d missing files; e.g.", [fmtArg(int32(expected.len))])
    if buf.len > 49:
      buf.setLen(49)
    return statusCorruption(buf, Leveldb.tableFileName(self.dbname, expected.keyAt(0)))

  stdSort(logs)
  for i in 0 ..< logs.len:
    s = self.recoverLogFile(logs[i], i == logs.len - 1, saveManifest, edit, addr maxSequence)
    if not s.ok:
      return s

    self.versions[].markFileNumberUsed(logs[i])
  if self.versions.lastSequence < maxSequence:
    self.versions.lastSequence = maxSequence
  LevelDbStatus()

proc recoverLogFile(self: LeveldbDBImpl, logNumber: uint64, lastLog: bool, saveManifest: ptr bool, edit: ptr LeveldbVersionEdit, maxSequence: ptr uint64): LevelDbStatus {.impl: "leveldbdbimpl_recoverLogFile".} =
  let fname = Leveldb.logFileName(self.dbname, logNumber)
  var file: LeveldbSequentialFile
  var status = self.env.newSequentialFile(fname, addr file)
  if not status.ok:
    self.maybeIgnoreError(addr status)
    return status

  let reporter = LeveldbDBImplLogReporter()
  reporter.env = self.env
  reporter.infoLog = self.options.infoLog
  reporter.fname = fname
  reporter.status = if self.options.paranoidChecks: addr status else: nil

  var reader: LeveldbLogReader
  construct(reader, file, reporter, true, 0)
  Leveldb.log(self.options.infoLog, "Recovering log #%llu", [fmtArg(logNumber)])

  var scratch = ""
  var record = LeveldbSlice()
  var batch: LeveldbWriteBatch
  construct(batch)
  var compactions = 0
  var mem: ptr LeveldbMemTable = nil
  while reader.readRecord(addr record, addr scratch) and status.ok:
    if record.size < 12:
      reporter.corruption(record.size, statusCorruption(ldbSlice("log record too small")))
      continue
    LeveldbWriteBatchInternal.setContents(addr batch, record)
    if mem == nil:
      mem = ldbNew(LeveldbMemTable)
      construct(mem[], self.internalComparator)
      memRef(mem)
    status = LeveldbWriteBatchInternal.insertInto(addr batch, mem)
    self.maybeIgnoreError(addr status)
    if not status.ok:
      break
    let lastSeq = LeveldbWriteBatchInternal.sequence(addr batch) +
      cast[uint64](int64(LeveldbWriteBatchInternal.count(addr batch))) - 1
    if lastSeq > maxSequence[]:
      maxSequence[] = lastSeq
    if mem[].approximateMemoryUsage() > self.options.writeBufferSize:
      inc compactions
      saveManifest[] = true
      status = self.writeLevel0Table(mem, edit, nil)
      memUnref(mem)
      mem = nil
      if not status.ok:

        break
  if file != nil:
    file.destruct()

  if status.ok and self.options.reuseLogs and lastLog and compactions == 0:
    var lfileSize: uint64
    if self.env.getFileSize(fname, addr lfileSize).ok and
        self.env.newAppendableFile(fname, addr self.logfile).ok:
      Leveldb.log(self.options.infoLog, "Reusing old log %s \n", [fmtArg(fname)])
      self.log = ldbNew(LeveldbLogWriter)
      construct(self.log[], self.logfile, lfileSize)
      self.logfileNumber = logNumber
      if mem != nil:
        self.mem = mem
        mem = nil
      else:

        self.mem = ldbNew(LeveldbMemTable)
        construct(self.mem[], self.internalComparator)
        memRef(self.mem)
  if mem != nil:

    if status.ok:
      saveManifest[] = true
      status = self.writeLevel0Table(mem, edit, nil)
    memUnref(mem)
  destruct(batch)
  destruct(reader)
  status

proc corruption(self: LeveldbDBImplLogReporter, bytes: uint32, s: LevelDbStatus) {.impl: "leveldbdbimpl_corruption".} =
  Leveldb.log(self.infoLog, "%s%s: dropping %d bytes; %s", [
    fmtArg(if self.status == nil: "(ignoring error) " else: ""),
    fmtArg(self.fname), fmtArg(cast[int32](bytes)), fmtArg(s.toString())])
  if self.status != nil and self.status[].ok:
    self.status[] = s

proc writeLevel0Table(self: LeveldbDBImpl, mem: ptr LeveldbMemTable, edit: ptr LeveldbVersionEdit, base: ptr LeveldbVersion): LevelDbStatus {.impl: "leveldbdbimpl_writeLevel0Table".} =
  let startMicros = self.env.nowMicros()
  var meta = LeveldbFileMetaData(refs: 0, allowedSeeks: 1 shl 30, fileSize: 0)
  meta.number = self.versions[].newFileNumber()
  self.pendingOutputs.incl(meta.number)
  let iter = mem[].newIterator()
  Leveldb.log(self.options.infoLog, "Level-0 table #%llu: started", [fmtArg(meta.number)])
  var s: LevelDbStatus
  block:
    self.mutex.unlock()
    s = Leveldb.buildTable(self.dbname, self.env, self.options, self.tableCache, iter, addr meta)
    self.mutex.lock()
  Leveldb.log(self.options.infoLog, "Level-0 table #%llu: %lld bytes %s", [
    fmtArg(meta.number), fmtArg(meta.fileSize), fmtArg(s.toString())])
  if iter != nil:
    iter.destruct()
  self.pendingOutputs.excl(meta.number)

  var level = 0'i32
  if s.ok and meta.fileSize > 0:
    let minUserKey = meta.smallest.userKey()
    let maxUserKey = meta.largest.userKey()
    if base != nil:
      level = base[].pickLevelForMemTableOutput(minUserKey, maxUserKey)
    edit[].addFile(level, meta.number, meta.fileSize, meta.smallest, meta.largest)
  var stats: LeveldbDBImplCompactionStats
  stats.micros = cast[int64](self.env.nowMicros() - startMicros)
  stats.bytesWritten = cast[int64](meta.fileSize)
  addStats(self.stats[level], stats)
  s

proc compactMemTable(self: LeveldbDBImpl) {.impl: "leveldbdbimpl_compactMemTable".} =
  var edit: LeveldbVersionEdit
  edit.clear()
  let base = self.versions.current
  base[].`ref`()
  var s = self.writeLevel0Table(self.imm, addr edit, base)
  base[].unref()
  if s.ok and self.shuttingDown != nil:
    s = statusIOError(ldbSlice("Deleting DB during memtable compaction"))

  if s.ok:
    edit.hasPrevLogNumber = true
    edit.prevLogNumber = 0
    edit.hasLogNumber = true
    edit.logNumber = self.logfileNumber
    s = self.versions[].logAndApply(addr edit, addr self.mutex)
  if s.ok:

    memUnref(self.imm)
    self.imm = nil
    self.hasImm = nil
    self.deleteObsoleteFiles()
  else:
    self.recordBackgroundError(s)
  destruct(edit)

proc recordBackgroundError(self: LeveldbDBImpl, s: LevelDbStatus) {.impl: "leveldbdbimpl_recordBackgroundError".} =
  if self.bgError.ok:
    self.bgError = s
    self.bgCv.signalAll()

proc compactRange(self: LeveldbDBImpl, begin: ptr LeveldbSlice, `end`: ptr LeveldbSlice) {.impl: "leveldbdbimpl_compactRange".} =
  var maxLevelWithFiles = 1'i32
  block:
    self.mutex.lock()
    let base = self.versions.current
    for level in 1 ..< ldbNumLevels:
      if base[].overlapInLevel(int32(level), begin, `end`):
        maxLevelWithFiles = int32(level)
    self.mutex.unlock()
  discard self.test_CompactMemTable()
  for level in 0 ..< maxLevelWithFiles:
    self.test_CompactRange(level, begin, `end`)

proc test_CompactMemTable(self: LeveldbDBImpl): LevelDbStatus {.impl: "leveldbdbimpl_testCompactMemTable".} =
  var s = self.write(LeveldbWriteOptions(sync: false), nil)
  if s.ok:

    self.mutex.lock()
    while self.imm != nil and self.bgError.ok:
      self.bgCv.wait()
    if self.imm != nil:
      s = self.bgError
    self.mutex.unlock()
  s

proc test_CompactRange(self: LeveldbDBImpl, level: int32, begin: ptr LeveldbSlice, `end`: ptr LeveldbSlice) {.impl: "leveldbdbimpl_testCompactRange".} =
  var beginStorage, endStorage: LeveldbInternalKey
  var manual: LeveldbDBImplManualCompaction
  manual.level = level
  manual.done = false
  if begin == nil:
    manual.begin = nil
  else:
    setInternalKey(beginStorage, begin[], ldbMaxSequenceNumber, ldbValueTypeForSeek)
    manual.begin = addr beginStorage
  if `end` == nil:
    manual.`end` = nil
  else:
    setInternalKey(endStorage, `end`[], 0, ldbTypeDeletion)
    manual.`end` = addr endStorage
  self.mutex.lock()
  while not manual.done and self.shuttingDown == nil and self.bgError.ok:
    if self.manualCompaction == nil:
      self.manualCompaction = addr manual
      self.maybeScheduleCompaction()
    else:
      self.bgCv.wait()
  if self.manualCompaction == addr manual:

    self.manualCompaction = nil
  self.mutex.unlock()

proc maybeScheduleCompaction(self: LeveldbDBImpl) {.impl: "leveldbdbimpl_maybeScheduleCompaction".} =
  if self.bgCompactionScheduled:
    discard
  elif self.shuttingDown != nil:
    discard
  elif self.imm == nil and self.suspendingCompaction != nil:
    discard
  elif not self.bgError.ok:
    discard
  elif self.imm == nil and self.manualCompaction == nil and not self.versions[].needsCompaction():
    discard
  else:
    self.bgCompactionScheduled = true
    self.env.schedule(bgWorkEntry, cast[pointer](self))

proc bgWork(T: typedesc[LeveldbDBImpl], db: pointer) {.impl: "leveldbdbimpl_bgWork".} =
  let self {.cursor.} = cast[LeveldbDBImpl](db)
  self.backgroundCall()

proc suspendCompaction(self: LeveldbDBImpl) {.impl: "leveldbdbimpl_suspendCompaction".} =
  Leveldb.log(self.options.infoLog, "BG suspend compaction\n", newSeq[FormatArg](0))
  self.mutex.lock()
  self.suspendingCompaction = cast[pointer](self)
  self.mutex.unlock()
  Leveldb.log(self.options.infoLog, "BG suspended\n", newSeq[FormatArg](0))

proc resumeCompaction(self: LeveldbDBImpl) {.impl: "leveldbdbimpl_resumeCompaction".} =
  Leveldb.log(self.options.infoLog, "BG resume compaction\n", newSeq[FormatArg](0))
  self.mutex.lock()
  self.suspendingCompaction = nil
  self.mutex.unlock()
  Leveldb.log(self.options.infoLog, "db BG resumed\n", newSeq[FormatArg](0))

proc backgroundCall(self: LeveldbDBImpl) {.impl: "leveldbdbimpl_backgroundCall".} =
  self.mutex.lock()
  if self.shuttingDown != nil:
    discard
  elif not self.bgError.ok:
    discard
  else:
    self.backgroundCompaction()
  self.bgCompactionScheduled = false

  if self.suspendingCompaction == nil:
    self.maybeScheduleCompaction()
  self.bgCv.signalAll()
  self.mutex.unlock()

proc backgroundCompaction(self: LeveldbDBImpl) {.impl: "leveldbdbimpl_backgroundCompaction".} =
  if self.imm != nil:
    self.compactMemTable()
    return
  var c: ptr LeveldbCompaction
  let isManual = self.manualCompaction != nil
  var manualEnd: LeveldbInternalKey
  if isManual:
    let m = self.manualCompaction
    c = self.versions[].compactRange(m.level, m.begin, m.`end`)
    m.done = c == nil
    if c != nil:
      manualEnd = c.inputs[0][c.inputs[0].len - 1].largest
    Leveldb.log(self.options.infoLog,
      "Manual compaction at level-%d from %s .. %s; will stop at %s\n", [
      fmtArg(m.level),
      fmtArg(if m.begin != nil: m.begin[].debugString() else: "(begin)"),
      fmtArg(if m.`end` != nil: m.`end`[].debugString() else: "(end)"),
      fmtArg(if m.done: "(end)" else: manualEnd.debugString())])
  else:
    c = self.versions[].pickCompaction()
  var status: LevelDbStatus
  if c == nil:
    discard
  elif not isManual and c[].isTrivialMove():

    let f = c.inputs[0][0]
    c.edit.deletedFiles.incl((c.level, f.number))
    c.edit.addFile(c.level + 1, f.number, f.fileSize, f.smallest, f.largest)
    status = self.versions[].logAndApply(addr c.edit, addr self.mutex)
    if not status.ok:
      self.recordBackgroundError(status)
    var tmp: LeveldbVersionSetLevelSummaryStorage
    Leveldb.log(self.options.infoLog, "Moved #%lld to level-%d %lld bytes %s: %s\n", [
      fmtArg(f.number), fmtArg(c.level + 1), fmtArg(f.fileSize),
      fmtArg(status.toString()), fmtArg($self.versions[].levelSummary(addr tmp))])
  else:
    let compact = ldbNew(LeveldbDBImplCompactionState)
    compact.compaction = c
    compact.outfile = nil
    compact.builder = nil
    compact.totalBytes = 0
    status = self.doCompactionWork(compact)
    if not status.ok:
      self.recordBackgroundError(status)
    self.cleanupCompaction(compact)
    c[].releaseInputs()
    self.deleteObsoleteFiles()
  if c != nil:
    destruct(c[])
    ldbDelete(c)
  if status.ok:
    discard
  elif self.shuttingDown != nil:
    discard
  elif self.suspendingCompaction != nil:
    discard
  else:
    Leveldb.log(self.options.infoLog, "Compaction error: %s", [fmtArg(status.toString())])
  if isManual:
    let m = self.manualCompaction
    if not status.ok:
      m.done = true
    if not m.done:

      m.tmpStorage = manualEnd
      m.begin = addr m.tmpStorage
    self.manualCompaction = nil

proc doCompactionWork(self: LeveldbDBImpl, compact: ptr LeveldbDBImplCompactionState): LevelDbStatus {.impl: "leveldbdbimpl_doCompactionWork".} =
  let startMicros = self.env.nowMicros()
  var immMicros = 0'i64
  Leveldb.log(self.options.infoLog, "Compacting %d@%d + %d@%d files", [
    fmtArg(int32(compact.compaction.inputs[0].len)), fmtArg(compact.compaction.level),
    fmtArg(int32(compact.compaction.inputs[1].len)), fmtArg(compact.compaction.level + 1)])
  if self.snapshots.next == self.snapshots:
    compact.smallestSnapshot = self.versions.lastSequence
  else:
    compact.smallestSnapshot = self.snapshots.next.number

  self.mutex.unlock()
  let input = self.versions[].makeInputIterator(compact.compaction)
  input.seekToFirst()
  var status: LevelDbStatus
  var ikey: LeveldbParsedInternalKey
  var currentUserKey = ""
  var hasCurrentUserKey = false
  var lastSequenceForKey = ldbMaxSequenceNumber
  while input.valid() and self.shuttingDown == nil:

    if self.hasImm != nil:
      let immStart = self.env.nowMicros()
      self.mutex.lock()
      if self.imm != nil:
        self.compactMemTable()
        self.bgCv.signalAll()
      self.mutex.unlock()
      immMicros += cast[int64](self.env.nowMicros() - immStart)
    let key = input.key()
    if compact.compaction[].shouldStopBefore(key) and compact.builder != nil:
      status = self.finishCompactionOutputFile(compact, input)
      if not status.ok:
        break

    var drop = false
    if not ldbParseInternalKey(key, ikey):

      currentUserKey.setLen(0)
      hasCurrentUserKey = false
      lastSequenceForKey = ldbMaxSequenceNumber
    else:
      if not hasCurrentUserKey or
          cast[int32](self.userComparator().compare(ikey.userKey, ldbSlice(currentUserKey))) != 0:

        currentUserKey.assign(ikey.userKey.data, ikey.userKey.size)
        hasCurrentUserKey = true
        lastSequenceForKey = ldbMaxSequenceNumber
      if lastSequenceForKey <= compact.smallestSnapshot:

        drop = true
      elif int32(ikey.kind) == 0 and
          ikey.sequence <= compact.smallestSnapshot and
          compact.compaction[].isBaseLevelForKey(ikey.userKey):

        drop = true
      lastSequenceForKey = ikey.sequence
    if not drop:

      if compact.builder == nil:
        status = self.openCompactionOutputFile(compact)
        if not status.ok:
          break
      if compact.builder[].numEntries() == 0:
        compact.outputs[compact.outputs.len - 1].smallest.decodeFrom(key)
      compact.outputs[compact.outputs.len - 1].largest.decodeFrom(key)
      compact.builder[].add(key, input.value())

      if compact.builder[].fileSize() >= compact.compaction.maxOutputFileSize:
        status = self.finishCompactionOutputFile(compact, input)
        if not status.ok:
          break
    input.next()
  if status.ok and self.shuttingDown != nil:
    status = statusIOError(ldbSlice("Deleting DB during compaction"))
  if status.ok and compact.builder != nil:
    status = self.finishCompactionOutputFile(compact, input)
  if status.ok:
    status = input.status()
  if input != nil:
    input.destruct()
  var stats: LeveldbDBImplCompactionStats
  stats.micros = cast[int64](self.env.nowMicros() - startMicros) - immMicros
  for which in 0 ..< 2:
    for i in 0 ..< compact.compaction.inputs[which].len:
      stats.bytesRead += cast[int64](compact.compaction.inputs[which][i].fileSize)
  for i in 0 ..< compact.outputs.len:
    stats.bytesWritten += cast[int64](compact.outputs[i].fileSize)
  self.mutex.lock()
  addStats(self.stats[compact.compaction.level + 1], stats)
  if status.ok:
    status = self.installCompactionResults(compact)
  if not status.ok:
    self.recordBackgroundError(status)
  var tmp: LeveldbVersionSetLevelSummaryStorage
  Leveldb.log(self.options.infoLog, "compacted to: %s", [fmtArg($self.versions[].levelSummary(addr tmp))])
  status

proc cleanupCompaction(self: LeveldbDBImpl, compact: ptr LeveldbDBImplCompactionState) {.impl: "leveldbdbimpl_cleanupCompaction".} =
  if compact.builder != nil:

    compact.builder[].abandon()
    destruct(compact.builder[])
    ldbDelete(compact.builder)
  if compact.outfile != nil:
    compact.outfile.destruct()
  for i in 0 ..< compact.outputs.len:
    self.pendingOutputs.excl(compact.outputs[i].number)
  ldbDelete(compact)

proc openCompactionOutputFile(self: LeveldbDBImpl, compact: ptr LeveldbDBImplCompactionState): LevelDbStatus {.impl: "leveldbdbimpl_openCompactionOutputFile".} =
  var fileNumber: uint64
  block:
    self.mutex.lock()
    fileNumber = self.versions[].newFileNumber()
    self.pendingOutputs.incl(fileNumber)
    var outp: LeveldbDBImplCompactionStateOutput
    outp.number = fileNumber
    outp.smallest.rep.setLen(0)
    outp.largest.rep.setLen(0)
    compact.outputs.add outp
    self.mutex.unlock()

  let fname = Leveldb.tableFileName(self.dbname, fileNumber)
  let s = self.env.newWritableFile(fname, addr compact.outfile)
  if s.ok:
    compact.builder = ldbNew(LeveldbTableBuilder)
    construct(compact.builder[], self.options, compact.outfile)
  s

proc finishCompactionOutputFile(self: LeveldbDBImpl, compact: ptr LeveldbDBImplCompactionState, input: LeveldbIterator): LevelDbStatus {.impl: "leveldbdbimpl_finishCompactionOutputFile".} =
  let outputNumber = compact.outputs[compact.outputs.len - 1].number

  var s = input.status()
  let currentEntries = compact.builder[].numEntries()
  if s.ok:
    s = compact.builder[].finish()
  else:
    compact.builder[].abandon()
  let currentBytes = compact.builder[].fileSize()
  compact.outputs[compact.outputs.len - 1].fileSize = currentBytes
  compact.totalBytes += currentBytes
  destruct(compact.builder[])
  ldbDelete(compact.builder)
  compact.builder = nil

  if s.ok:
    s = compact.outfile.sync()
  if s.ok:
    s = compact.outfile.close()
  if compact.outfile != nil:
    compact.outfile.destruct()
  compact.outfile = nil
  if s.ok and currentEntries > 0:

    let iter = self.tableCache[].newIterator(ldbReadOptions(),
      outputNumber, currentBytes, nil)
    s = iter.status()
    if iter != nil:
      iter.destruct()
    if s.ok:
      Leveldb.log(self.options.infoLog, "Generated table #%llu@%d: %lld keys, %lld bytes", [
        fmtArg(outputNumber), fmtArg(compact.compaction.level), fmtArg(currentEntries), fmtArg(currentBytes)])
  s

proc installCompactionResults(self: LeveldbDBImpl, compact: ptr LeveldbDBImplCompactionState): LevelDbStatus {.impl: "leveldbdbimpl_installCompactionResults".} =
  Leveldb.log(self.options.infoLog, "Compacted %d@%d + %d@%d files => %lld bytes", [
    fmtArg(int32(compact.compaction.inputs[0].len)), fmtArg(compact.compaction.level),
    fmtArg(int32(compact.compaction.inputs[1].len)), fmtArg(compact.compaction.level + 1),
    fmtArg(compact.totalBytes)])

  compact.compaction[].addInputDeletions(addr compact.compaction.edit)
  let level = compact.compaction.level
  for i in 0 ..< compact.outputs.len:
    compact.compaction.edit.addFile(level + 1, compact.outputs[i].number, compact.outputs[i].fileSize,
      compact.outputs[i].smallest, compact.outputs[i].largest)
  self.versions[].logAndApply(addr compact.compaction.edit, addr self.mutex)

proc newInternalIterator(self: LeveldbDBImpl, options: LeveldbReadOptions, latestSnapshot: ptr uint64, seed: ptr uint32): LeveldbIterator {.impl: "leveldbdbimpl_newInternalIterator".} =
  let cleanup = ldbNew(LeveldbDBImplIterState)
  self.mutex.lock()
  latestSnapshot[] = self.versions.lastSequence

  var list: seq[LeveldbIterator]
  list.add self.mem[].newIterator()
  memRef(self.mem)
  if self.imm != nil:
    list.add self.imm[].newIterator()
    memRef(self.imm)
  self.versions.current[].addIterators(options, addr list)
  let internalIter = Leveldb.newMergingIterator(self.internalComparator, cast[ptr UncheckedArray[LeveldbIterator]](addr list[0]), int32(list.len))
  self.versions.current[].`ref`()
  cleanup.mu = addr self.mutex
  cleanup.mem = self.mem
  cleanup.imm = self.imm
  cleanup.version = self.versions.current
  internalIter.registerCleanup(cleanupIteratorStateCb, cleanup, nil)
  self.seed += 1
  seed[] = self.seed
  self.mutex.unlock()
  internalIter

proc cleanupIteratorState(T: typedesc[Leveldb], arg1: pointer, arg2: pointer) {.impl: "leveldbdbimpl_cleanupIteratorState".} =
  let state = cast[ptr LeveldbDBImplIterState](arg1)
  state.mu[].lock()
  memUnref(state.mem)
  if state.imm != nil: memUnref(state.imm)
  state.version[].unref()
  state.mu[].unlock()
  ldbDelete(state)

proc test_NewInternalIterator(self: LeveldbDBImpl): LeveldbIterator {.impl: "leveldbdbimpl_testNewInternalIterator".} =
  var ignored: uint64
  var ignoredSeed: uint32
  self.newInternalIterator(ldbReadOptions(), addr ignored, addr ignoredSeed)

proc test_MaxNextLevelOverlappingBytes(self: LeveldbDBImpl): int64 {.impl: "leveldbdbimpl_testMaxNextLevelOverlappingBytes".} =
  self.mutex.lock()
  result = self.versions[].maxNextLevelOverlappingBytes()
  self.mutex.unlock()

proc get(self: LeveldbDBImpl, options: LeveldbReadOptions, key: LeveldbSlice, value: ptr string): LevelDbStatus {.impl: "leveldbdbimpl_get".} =
  var s: LevelDbStatus
  self.mutex.lock()
  var snapshot: uint64
  if options.snapshot != nil:
    snapshot = cast[LeveldbSnapshotImpl](options.snapshot).number
  else:
    snapshot = self.versions.lastSequence
  let mem = self.mem
  let imm = self.imm
  let current = self.versions.current
  memRef(mem)
  if imm != nil: memRef(imm)
  current[].`ref`()
  var haveStatUpdate = false
  var stats: LeveldbVersionGetStats

  block:
    self.mutex.unlock()

    var lkey: LeveldbLookupKey
    construct(lkey, key, snapshot)
    if mem[].get(lkey, value, addr s):
      discard
    elif imm != nil and imm[].get(lkey, value, addr s):
      discard
    else:
      s = current[].get(options, lkey, value, addr stats)
      haveStatUpdate = true
    self.mutex.lock()
    ldbDestroyLookupKey(lkey)
  if haveStatUpdate and current[].updateStats(stats):
    self.maybeScheduleCompaction()
  memUnref(mem)
  if imm != nil: memUnref(imm)
  current[].unref()
  self.mutex.unlock()
  s

proc newIterator(self: LeveldbDBImpl, options: LeveldbReadOptions): LeveldbIterator {.impl: "leveldbdbimpl_newIterator".} =
  var latestSnapshot: uint64
  var seed: uint32
  let iter = self.newInternalIterator(options, addr latestSnapshot, addr seed)
  Leveldb.newDBIterator(self, self.userComparator(), iter,
    (if options.snapshot != nil: cast[LeveldbSnapshotImpl](options.snapshot).number else: latestSnapshot),
    seed)

proc recordReadSample(self: LeveldbDBImpl, key: LeveldbSlice) {.impl: "leveldbdbimpl_recordReadSample".} =
  self.mutex.lock()
  if self.versions.current[].recordReadSample(key):
    self.maybeScheduleCompaction()
  self.mutex.unlock()

proc getSnapshot(self: LeveldbDBImpl): LeveldbSnapshot {.impl: "leveldbdbimpl_getSnapshot".} =
  self.mutex.lock()

  let s = LeveldbSnapshotImpl()
  s.number = self.versions.lastSequence
  s.list = cast[pointer](self.snapshots)
  s.next = self.snapshots
  s.prev = self.snapshots.prev
  s.prev.next = s
  s.next.prev = s

  GC_ref(s)
  self.mutex.unlock()
  s

proc releaseSnapshot(self: LeveldbDBImpl, snapshot: LeveldbSnapshot) {.impl: "leveldbdbimpl_releaseSnapshot".} =
  self.mutex.lock()

  let s {.cursor.} = cast[LeveldbSnapshotImpl](snapshot)
  s.prev.next = s.next
  s.next.prev = s.prev
  if s != nil:
    s.destruct()
    s.prev = nil
    s.next = nil
    GC_unref(s)
  self.mutex.unlock()

proc put(self: LeveldbDBImpl, o: LeveldbWriteOptions, key: LeveldbSlice, val: LeveldbSlice): LevelDbStatus {.impl: "leveldbdbimpl_put".} =
  LeveldbDB_put(self, o, key, val)

proc delete(self: LeveldbDBImpl, options: LeveldbWriteOptions, key: LeveldbSlice): LevelDbStatus {.impl: "leveldbdbimpl_delete".} =
  LeveldbDB_delete(self, options, key)

proc write(self: LeveldbDBImpl, options: LeveldbWriteOptions, myBatch: ptr LeveldbWriteBatch): LevelDbStatus {.impl: "leveldbdbimpl_write".} =
  var w: LeveldbDBImplWriter
  construct(w.cv, addr self.mutex)
  w.batch = myBatch
  w.sync = options.sync
  w.done = false
  self.mutex.lock()
  self.writers.add addr w
  let wp = addr w
  while not w.done and wp != self.writers[0]:
    w.cv.wait()
  if w.done:
    result = w.status
    self.mutex.unlock()
    destruct(w.cv)
    return

  var status = self.makeRoomForWrite(myBatch == nil)
  var lastSequence = self.versions.lastSequence
  var lastWriter = wp
  if status.ok and myBatch != nil:
    let updates = self.buildBatchGroup(addr lastWriter)
    LeveldbWriteBatchInternal.setSequence(updates, lastSequence + 1)
    lastSequence += cast[uint64](int64(LeveldbWriteBatchInternal.count(updates)))

    block:
      self.mutex.unlock()
      status = self.log[].addRecord(LeveldbWriteBatchInternal.contents(updates))
      var syncError = false
      if status.ok and options.sync:
        status = self.logfile.sync()
        if not status.ok:
          syncError = true
      if status.ok:
        status = LeveldbWriteBatchInternal.insertInto(updates, self.mem)
      self.mutex.lock()
      if syncError:

        self.recordBackgroundError(status)
    if updates == self.tmpBatch:
      self.tmpBatch[].clear()
    self.versions.lastSequence = lastSequence
  while true:
    let ready = self.writers[0]
    self.writers.delete(0)
    if ready != wp:
      ready.status = status
      ready.done = true
      ready.cv.signal()
    if ready == lastWriter:
      break

  if self.writers.len != 0:
    self.writers[0].cv.signal()
  self.mutex.unlock()
  destruct(w.cv)
  status

proc makeRoomForWrite(self: LeveldbDBImpl, force: bool): LevelDbStatus {.impl: "leveldbdbimpl_makeRoomForWrite".} =
  var force = force
  var allowDelay = not force
  var s: LevelDbStatus
  while true:
    if not self.bgError.ok:

      s = self.bgError
      break
    elif allowDelay and self.versions[].numLevelFiles(0) >= kL0SlowdownWritesTrigger:

      self.mutex.unlock()
      self.env.sleepForMicroseconds(1000)
      allowDelay = false
      self.mutex.lock()
    elif not force and self.mem[].approximateMemoryUsage() <= self.options.writeBufferSize:

      break
    elif self.suspendingCompaction != nil:

      break
    elif self.imm != nil:

      Leveldb.log(self.options.infoLog, "Current memtable full; waiting...\n", newSeq[FormatArg](0))
      self.bgCv.wait()
    elif self.versions[].numLevelFiles(0) >= kL0StopWritesTrigger:

      Leveldb.log(self.options.infoLog, "Too many L0 files; waiting...\n", newSeq[FormatArg](0))
      self.bgCv.wait()
    else:

      let newLogNumber = self.versions[].newFileNumber()
      var lfile: LeveldbWritableFile = nil
      s = self.env.newWritableFile(Leveldb.logFileName(self.dbname, newLogNumber), addr lfile)
      if not s.ok:

        self.versions[].reuseFileNumber(newLogNumber)
        break
      if self.log != nil:
        destruct(self.log[])
        ldbDelete(self.log)
      if self.logfile != nil:
        self.logfile.destruct()
      self.logfile = lfile
      self.logfileNumber = newLogNumber
      self.log = ldbNew(LeveldbLogWriter)
      construct(self.log[], lfile)
      self.imm = self.mem
      self.hasImm = self.imm
      self.mem = ldbNew(LeveldbMemTable)
      construct(self.mem[], self.internalComparator)
      memRef(self.mem)
      force = false
      if self.suspendingCompaction == nil:
        self.maybeScheduleCompaction()
  s

proc buildBatchGroup(self: LeveldbDBImpl, lastWriter: ptr ptr LeveldbDBImplWriter): ptr LeveldbWriteBatch {.impl: "leveldbdbimpl_buildBatchGroup".} =
  let first = self.writers[0]
  var res = first.batch
  var size = LeveldbWriteBatchInternal.byteSize(first.batch)

  var maxSize = 1'u32 shl 20
  if size <= (128'u32 shl 10):
    maxSize = size + (128'u32 shl 10)
  lastWriter[] = first
  for i in 1 ..< self.writers.len:
    let w = self.writers[i]
    if w.sync and not first.sync:

      break
    if w.batch != nil:
      size += LeveldbWriteBatchInternal.byteSize(w.batch)
      if size > maxSize:

        break

      if res == first.batch:

        res = self.tmpBatch
        LeveldbWriteBatchInternal.append(res, first.batch)
      LeveldbWriteBatchInternal.append(res, w.batch)
    lastWriter[] = w
  res

proc getProperty(self: LeveldbDBImpl, property: LeveldbSlice, value: ptr string): bool {.impl: "leveldbdbimpl_getProperty".} =
  value[].setLen(0)
  self.mutex.lock()
  defer: self.mutex.unlock()
  var input = property
  let prefix = ldbSlice("leveldb.")
  if not ldbStartsWith(input, prefix):
    return false
  ldbRemovePrefix(input, prefix.size)
  if ldbStartsWith(input, ldbSlice("num-files-at-level")):
    ldbRemovePrefix(input, 18)
    var level: uint64
    let ok = isTrue(Leveldb.consumeDecimalNumber(addr input, addr level)) and input.size == 0
    if not ok or level >= uint64(ldbNumLevels):
      return false
    else:
      value[] = Util.format("%d", [fmtArg(self.versions[].numLevelFiles(int32(level)))])
      return true
  elif ldbEquals(input, ldbSlice("stats")):
    value[].add "                               Compactions\nLevel  Files Size(MB) Time(sec) Read(MB) Write(MB)\n--------------------------------------------------\n"
    for level in 0 ..< ldbNumLevels:
      let files = self.versions[].numLevelFiles(int32(level))
      if self.stats[level].micros > 0 or files > 0:

        var buf = Util.format("%3d %8d %8.0f %9.0f %8.0f %9.0f\n", [
          fmtArg(int32(level)), fmtArg(files),
          fmtArg(float64(self.versions[].numLevelBytes(int32(level))) * 9.5367431640625e-07),
          fmtArg(float64(self.stats[level].micros) * 1e-06),
          fmtArg(float64(self.stats[level].bytesRead) * 9.5367431640625e-07),
          fmtArg(float64(self.stats[level].bytesWritten) * 9.5367431640625e-07)])
        if buf.len > 199:
          buf.setLen(199)
        value[].add buf
    return true
  elif ldbEquals(input, ldbSlice("sstables")):
    value[] = self.versions.current[].debugString()
    return true
  elif ldbEquals(input, ldbSlice("approximate-memory-usage")):
    var totalUsage = uint32(self.options.blockCache.totalCharge())
    if self.mem != nil:
      totalUsage += self.mem[].approximateMemoryUsage()
    if self.imm != nil:
      totalUsage += self.imm[].approximateMemoryUsage()
    value[].add Util.format("%llu", [fmtArg(uint64(totalUsage))])
    return true
  false

proc getApproximateSizes(self: LeveldbDBImpl, ranges: ptr LeveldbRange, n: int32, sizes: ptr uint64) {.impl: "leveldbdbimpl_getApproximateSizes".} =
  var v: ptr LeveldbVersion
  block:
    self.mutex.lock()
    self.versions.current[].`ref`()
    v = self.versions.current
    self.mutex.unlock()
  let rangeList = cast[ptr UncheckedArray[LeveldbRange]](ranges)
  let outSizes = cast[ptr UncheckedArray[uint64]](sizes)
  for i in 0 ..< int(n):

    var k1, k2: LeveldbInternalKey
    setInternalKey(k1, rangeList[i].start, ldbMaxSequenceNumber, ldbValueTypeForSeek)
    setInternalKey(k2, rangeList[i].limit, ldbMaxSequenceNumber, ldbValueTypeForSeek)
    let start = self.versions[].approximateOffsetOf(v, k1)
    let limit = self.versions[].approximateOffsetOf(v, k2)
    outSizes[i] = if limit >= start: limit - start else: 0'u64
  block:
    self.mutex.lock()
    v[].unref()
    self.mutex.unlock()

proc destroyDB(T: typedesc[Leveldb], dbname: string, options: LeveldbOptions): LevelDbStatus {.impl: "leveldbdbimpl_destroyDB".} =
  let env = options.env
  var filenames: seq[string]

  discard env.getChildren(dbname, addr filenames)
  if filenames.len == 0:
    return LevelDbStatus()
  var lock: LeveldbFileLock
  let lockname = Leveldb.lockFileName(dbname)
  var res = env.lockFile(lockname, addr lock)
  if res.ok:
    var number: uint64
    var fileType: LeveldbFileType
    for i in 0 ..< filenames.len:
      if isTrue(Leveldb.parseFileName(filenames[i], addr number, addr fileType)) and
          int32(fileType) != 1:
        let del = env.deleteFile(dbname & "/" & filenames[i])
        if res.ok and not del.ok:
          res = del
    discard env.unlockFile(lock)
    discard env.deleteFile(lockname)
    discard env.deleteDir(dbname)
  res

proc destruct(self: LeveldbDBImplLogReporter) {.impl: "leveldbdbimpl_destructV2".} = discard
