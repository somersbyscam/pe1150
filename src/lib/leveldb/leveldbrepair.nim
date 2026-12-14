import api
import statushelpers

proc findFiles(self: var LeveldbRepairer): LevelDbStatus =
  var filenames: seq[string]
  let status = self.env.getChildren(self.dbname, addr filenames)
  if not status.ok:
    return status
  if filenames.len == 0:
    return statusIOError(self.dbname, "repair found no files")
  var number: uint64
  var fileType: LeveldbFileType
  for i in 0 ..< filenames.len:
    if isTrue(Leveldb.parseFileName(filenames[i], addr number, addr fileType)):
      if int32(fileType) == 3:
        self.manifests.add filenames[i]
      else:
        if number + 1 > self.nextFileNumber:
          self.nextFileNumber = number + 1
        if int32(fileType) == 0:
          self.logs.add number
        elif int32(fileType) == 2:
          self.tableNumbers.add number
        else:
          discard
  status

proc convertLogToTable(self: var LeveldbRepairer, log: uint64): LevelDbStatus =
  let logname = Leveldb.logFileName(self.dbname, log)
  var lfile: LeveldbSequentialFile
  var status = self.env.newSequentialFile(logname, addr lfile)
  if not status.ok:
    return status

  let reporter = LeveldbRepairerLogReporter()
  reporter.env = self.env
  reporter.infoLog = self.options.infoLog
  reporter.lognum = log

  var reader: LeveldbLogReader
  construct(reader, lfile, reporter, false, 0)

  var scratch = ""
  var record = LeveldbSlice()
  var batch: LeveldbWriteBatch
  construct(batch)
  var mem = ldbNew(LeveldbMemTable)
  construct(mem[], self.icmp)
  memRef(mem)
  var counter = 0'i32
  while reader.readRecord(addr record, addr scratch):
    if record.size < 12:
      reporter.corruption(record.size, statusCorruption(ldbSlice("log record too small")))
      continue
    LeveldbWriteBatchInternal.setContents(addr batch, record)
    status = LeveldbWriteBatchInternal.insertInto(addr batch, mem)
    if status.ok:
      counter += LeveldbWriteBatchInternal.count(addr batch)
    else:
      Leveldb.log(self.options.infoLog, "Log #%llu: ignoring %s", [fmtArg(log), fmtArg(status.toString())])
      status = LevelDbStatus()
  if lfile != nil:
    lfile.destruct()

  var meta = LeveldbFileMetaData(refs: 0, allowedSeeks: 1 shl 30, fileSize: 0)
  meta.number = self.nextFileNumber
  self.nextFileNumber += 1
  let iter = mem[].newIterator()
  status = Leveldb.buildTable(self.dbname, self.env, self.options, self.tableCache, iter, addr meta)
  if iter != nil:
    iter.destruct()
  memUnref(mem)
  mem = nil
  if status.ok:
    if meta.fileSize > 0:
      self.tableNumbers.add meta.number
  Leveldb.log(self.options.infoLog, "Log #%llu: %d ops saved to Table #%llu %s", [
    fmtArg(log), fmtArg(counter), fmtArg(meta.number), fmtArg(status.toString())])
  destruct(batch)
  destruct(reader)
  status

proc convertLogFilesToTables(self: var LeveldbRepairer) =
  for i in 0 ..< self.logs.len:
    let logname = Leveldb.logFileName(self.dbname, self.logs[i])
    let status = self.convertLogToTable(self.logs[i])
    if not status.ok:
      Leveldb.log(self.options.infoLog, "Log #%llu: ignoring conversion error: %s", [
        fmtArg(self.logs[i]), fmtArg(status.toString())])
    self.archiveFile(logname)

proc newTableIterator(self: var LeveldbRepairer, meta: LeveldbFileMetaData): LeveldbIterator =
  var r = ldbReadOptions()
  r.verifyChecksums = self.options.paranoidChecks
  self.tableCache[].newIterator(r, meta.number, meta.fileSize, nil)

proc repairTable(self: var LeveldbRepairer, src: string, tInfo: LeveldbRepairerTableInfo) =
  var t = tInfo
  let copy = Leveldb.tableFileName(self.dbname, self.nextFileNumber)
  self.nextFileNumber += 1
  var file: LeveldbWritableFile
  var s = self.env.newWritableFile(copy, addr file)
  if not s.ok:
    return
  var builder = ldbNew(LeveldbTableBuilder)
  construct(builder[], self.options, file)

  let iter = self.newTableIterator(t.meta)
  var counter = 0'i32
  iter.seekToFirst()
  while iter.valid():
    builder[].add(iter.key(), iter.value())
    inc counter
    iter.next()
  if iter != nil:
    iter.destruct()
  self.archiveFile(src)
  if counter == 0:
    builder[].abandon()
  else:
    s = builder[].finish()
    if s.ok:
      t.meta.fileSize = builder[].fileSize()
  destruct(builder[])
  ldbDelete(builder)
  builder = nil
  if s.ok:
    s = file.close()
  if file != nil:
    file.destruct()
  file = nil
  if counter > 0 and s.ok:
    let orig = Leveldb.tableFileName(self.dbname, t.meta.number)
    s = self.env.renameFile(copy, orig)
    if s.ok:
      Leveldb.log(self.options.infoLog, "Table #%llu: %d entries repaired", [fmtArg(t.meta.number), fmtArg(counter)])
      self.tables.add t
  if not s.ok:
    discard self.env.deleteFile(copy)

proc scanTable(self: var LeveldbRepairer, number: uint64) =
  var t: LeveldbRepairerTableInfo
  t.meta = LeveldbFileMetaData(refs: 0, allowedSeeks: 1 shl 30, fileSize: 0)
  t.meta.number = number
  var fname = Leveldb.tableFileName(self.dbname, number)
  var status = self.env.getFileSize(fname, addr t.meta.fileSize)
  if not status.ok:

    fname = Leveldb.sstTableFileName(self.dbname, number)
    let s2 = self.env.getFileSize(fname, addr t.meta.fileSize)
    if s2.ok:
      status = LevelDbStatus()
  if not status.ok:
    self.archiveFile(Leveldb.tableFileName(self.dbname, number))
    self.archiveFile(Leveldb.sstTableFileName(self.dbname, number))
    Leveldb.log(self.options.infoLog, "Table #%llu: dropped: %s", [fmtArg(t.meta.number), fmtArg(status.toString())])
    return

  var counter = 0'i32
  let iter = self.newTableIterator(t.meta)
  var empty = true
  var parsed: LeveldbParsedInternalKey
  t.maxSequence = 0
  iter.seekToFirst()
  while iter.valid():
    let key = iter.key()
    if not ldbParseInternalKey(key, parsed):
      Leveldb.log(self.options.infoLog, "Table #%llu: unparsable key %s", [
        fmtArg(t.meta.number), fmtArg($Leveldb.escapeString(key))])
      iter.next()
      continue
    inc counter
    if empty:
      empty = false
      t.meta.smallest.decodeFrom(key)
    t.meta.largest.decodeFrom(key)
    if parsed.sequence > t.maxSequence:
      t.maxSequence = parsed.sequence
    iter.next()
  if not iter.status().ok:
    status = iter.status()
  if iter != nil:
    iter.destruct()
  Leveldb.log(self.options.infoLog, "Table #%llu: %d entries %s", [
    fmtArg(t.meta.number), fmtArg(counter), fmtArg(status.toString())])
  if status.ok:
    self.tables.add t
  else:
    self.repairTable(fname, t)

proc extractMetaData(self: var LeveldbRepairer) =
  var i = 0
  while i < self.tableNumbers.len:
    self.scanTable(self.tableNumbers[i])
    inc i

proc writeDescriptor(self: var LeveldbRepairer): LevelDbStatus =
  let tmp = Leveldb.tempFileName(self.dbname, 1)
  var file: LeveldbWritableFile
  var status = self.env.newWritableFile(tmp, addr file)
  if not status.ok:
    return status
  var maxSequence = 0'u64
  for i in 0 ..< self.tables.len:
    if maxSequence < self.tables[i].maxSequence:
      maxSequence = self.tables[i].maxSequence
  self.edit.hasComparator = true
  self.edit.comparator = $self.icmp.userComparator.name()
  self.edit.hasLogNumber = true
  self.edit.logNumber = 0
  self.edit.hasNextFileNumber = true
  self.edit.nextFileNumber = self.nextFileNumber
  self.edit.hasLastSequence = true
  self.edit.lastSequence = maxSequence
  for i in 0 ..< self.tables.len:

    self.edit.addFile(0, self.tables[i].meta.number, self.tables[i].meta.fileSize,
      self.tables[i].meta.smallest, self.tables[i].meta.largest)
  block:
    var log: LeveldbLogWriter
    construct(log, file)
    var record = ""
    self.edit.encodeTo(addr record)
    status = log.addRecord(ldbSlice(record))
    destruct(log)
  if status.ok:
    status = file.close()
  if file != nil:
    file.destruct()
  file = nil
  if not status.ok:
    discard self.env.deleteFile(tmp)
  else:

    for i in 0 ..< self.manifests.len:
      self.archiveFile(self.dbname & "/" & self.manifests[i])

    status = self.env.renameFile(tmp, Leveldb.descriptorFileName(self.dbname, 1))
    if status.ok:
      status = Leveldb.setCurrentFile(self.env, self.dbname, 1)
    else:
      discard self.env.deleteFile(tmp)
  status

proc repairDB(T: typedesc[Leveldb], dbname: string, options: LeveldbOptions): LevelDbStatus {.impl: "leveldbrepair_repairDB".} =
  var repairer: LeveldbRepairer
  repairer.dbname = dbname
  repairer.env = options.env
  repairer.icmp = LeveldbInternalKeyComparator(userComparator: options.comparator)
  repairer.ipolicy = LeveldbInternalFilterPolicy(userPolicy: options.filterPolicy)
  repairer.options = Leveldb.sanitizeOptions(dbname, repairer.icmp, repairer.ipolicy, options)
  repairer.ownsInfoLog = repairer.options.infoLog != options.infoLog
  repairer.ownsCache = repairer.options.blockCache != options.blockCache
  repairer.nextFileNumber = 1
  repairer.edit.clear()

  repairer.tableCache = ldbNew(LeveldbTableCache)
  construct(repairer.tableCache[], repairer.dbname, addr repairer.options, 10)

  var status = repairer.findFiles()
  if status.ok:
    repairer.convertLogFilesToTables()
    repairer.extractMetaData()
    status = repairer.writeDescriptor()
  if status.ok:
    var bytes = 0'u64
    for i in 0 ..< repairer.tables.len:
      bytes += repairer.tables[i].meta.fileSize
    Leveldb.log(repairer.options.infoLog,
      "**** Repaired leveldb %s; recovered %d files; %llu bytes. Some data may have been lost. ****", [
      fmtArg(repairer.dbname), fmtArg(int32(repairer.tables.len)), fmtArg(bytes)])

  destruct(repairer.tableCache[])
  ldbDelete(repairer.tableCache)
  if repairer.ownsInfoLog and repairer.options.infoLog != nil:
    repairer.options.infoLog.destruct()
  if repairer.ownsCache and repairer.options.blockCache != nil:
    repairer.options.blockCache.destruct()
  destruct(repairer.edit)
  status
