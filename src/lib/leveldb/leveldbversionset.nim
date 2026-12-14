import api
import statushelpers

const
  kTargetFileSize = 2 * 1048576
  kExpandedCompactionByteSizeLimit = 25'i64 * kTargetFileSize
  kL0CompactionTrigger = 4

proc maxBytesForLevel(level: int32): float64 =
  var res = 10.0 * 1048576.0
  var level = level
  while level > 1:
    res *= 10.0
    dec level
  res

proc getFileIteratorCb(arg: pointer, options: LeveldbReadOptions, fileValue: LeveldbSlice): LeveldbIterator {.nimcall, raises: [].} =
  Leveldb.getFileIterator(arg, options, fileValue)

proc icmpCompare(icmp: LeveldbInternalKeyComparator, a, b: LeveldbInternalKey): int32 =
  cast[int32](icmp.compare(a.encode(), b.encode()))

proc bySmallestKey(icmp: LeveldbInternalKeyComparator, f1, f2: ptr LeveldbFileMetaData): bool =
  let r = icmpCompare(icmp, f1.smallest, f2.smallest)
  if r != 0:
    r < 0
  else:
    f1.number < f2.number

proc findFile(T: typedesc[Leveldb], icmp: LeveldbInternalKeyComparator, files: seq[ptr LeveldbFileMetaData], key: LeveldbSlice): int32 {.impl: "leveldbversionset_findFile".} =
  var left = 0'u32
  var right = uint32(files.len)
  while left < right:
    let mid = (left + right) div 2
    let f = files[mid]
    if cast[int32](icmp.compare(f.largest.encode(), key)) < 0:

      left = mid + 1
    else:
      right = mid
  cast[int32](right)

proc afterFile(ucmp: LeveldbComparator, userKey: ptr LeveldbSlice, f: ptr LeveldbFileMetaData): bool =
  userKey != nil and cast[int32](ucmp.compare(userKey[], f.largest.userKey())) > 0

proc beforeFile(ucmp: LeveldbComparator, userKey: ptr LeveldbSlice, f: ptr LeveldbFileMetaData): bool =
  userKey != nil and cast[int32](ucmp.compare(userKey[], f.smallest.userKey())) < 0

proc someFileOverlapsRange(T: typedesc[Leveldb], icmp: LeveldbInternalKeyComparator, disjointSortedFiles: bool, files: seq[ptr LeveldbFileMetaData], smallestUserKey: ptr LeveldbSlice, largestUserKey: ptr LeveldbSlice): bool {.impl: "leveldbversionset_someFileOverlapsRange".} =
  let ucmp = icmp.userComparator
  if not disjointSortedFiles:

    for i in 0 ..< files.len:
      let f = files[i]
      if afterFile(ucmp, smallestUserKey, f) or beforeFile(ucmp, largestUserKey, f):
        discard
      else:
        return true
    return false

  var index = 0'u32
  if smallestUserKey != nil:

    var small: LeveldbInternalKey
    setInternalKey(small, smallestUserKey[], ldbMaxSequenceNumber, ldbValueTypeForSeek)
    index = cast[uint32](Leveldb.findFile(icmp, files, small.encode()))
  if index >= uint32(files.len):

    return false
  not beforeFile(ucmp, largestUserKey, files[index])

proc getFileIterator(T: typedesc[Leveldb], arg: pointer, options: LeveldbReadOptions, fileValue: LeveldbSlice): LeveldbIterator {.impl: "leveldbversionset_getFileIterator".} =
  let cache = cast[ptr LeveldbTableCache](arg)
  if fileValue.size != 16:
    Leveldb.newErrorIterator(statusCorruption(ldbSlice("FileReader invoked with unexpected value")))
  else:
    cache[].newIterator(options, ldbDecodeFixed64(fileValue.data), ldbDecodeFixed64(ldbAt(fileValue.data, 8)), nil)

proc newestFirst(T: typedesc[Leveldb], a: ptr LeveldbFileMetaData, b: ptr LeveldbFileMetaData): bool {.impl: "leveldbversionset_newestFirst".} =
  a.number > b.number

proc saveValue(T: typedesc[Leveldb], arg: pointer, ikey: LeveldbSlice, v: LeveldbSlice) {.impl: "leveldbversionset_saveValue".} =
  let s = cast[ptr LeveldbVersionSaver](arg)
  var parsedKey: LeveldbParsedInternalKey
  if not ldbParseInternalKey(ikey, parsedKey):
    s.state = 3
  else:
    if cast[int32](s.ucmp.compare(parsedKey.userKey, s.userKey)) == 0:
      s.state = if parsedKey.kind == ldbTypeValue: 1 else: 2
      if s.state == 1 and s.value != nil:
        s.value[].assign(v.data, v.size)

proc construct(self: var LeveldbVersionSet, dbname: string, options: ptr LeveldbOptions, tableCache: ptr LeveldbTableCache, cmp: LeveldbInternalKeyComparator) {.impl: "leveldbversionset_construct".} =
  self.env = options.env
  self.dbname = dbname
  self.options = options
  self.tableCache = tableCache
  self.icmp = LeveldbInternalKeyComparator(userComparator: cmp.userComparator)
  self.nextFileNumber = 2
  self.manifestFileNumber = 0
  self.lastSequence = 0
  self.logNumber = 0
  self.prevLogNumber = 0
  self.descriptorFile = nil
  self.descriptorLog = nil
  initVersion(self.dummyVersions, addr self)
  self.current = nil
  self.appendVersion(newVersion(addr self))

proc appendVersion(self: var LeveldbVersionSet, v: ptr LeveldbVersion) {.impl: "leveldbversionset_appendVersion".} =
  if self.current != nil:
    self.current[].unref()
  self.current = v
  v[].`ref`()

  v.prev = self.dummyVersions.prev
  v.next = addr self.dummyVersions
  v.prev.next = v
  v.next.prev = v

proc destruct(self: var LeveldbVersionSet) {.impl: "leveldbversionset_destruct".} =
  self.current[].unref()
  if self.descriptorLog != nil:
    destruct(self.descriptorLog[])
    ldbDelete(self.descriptorLog)
  if self.descriptorFile != nil:
    self.descriptorFile.destruct()

  destruct(self.dummyVersions)

proc logAndApply(self: var LeveldbVersionSet, edit: ptr LeveldbVersionEdit, mu: ptr LeveldbPortMutex): LevelDbStatus {.impl: "leveldbversionset_logAndApply".} =
  if edit.hasLogNumber:
    discard
  else:
    edit.hasLogNumber = true
    edit.logNumber = self.logNumber
  if not edit.hasPrevLogNumber:
    edit.hasPrevLogNumber = true
    edit.prevLogNumber = self.prevLogNumber
  edit.hasNextFileNumber = true
  edit.nextFileNumber = self.nextFileNumber
  edit.hasLastSequence = true
  edit.lastSequence = self.lastSequence
  let v = newVersion(addr self)
  block:
    var builder: LeveldbVersionSetBuilder
    construct(builder, addr self, self.current)
    builder.apply(edit)
    builder.saveTo(v)
    destruct(builder)
  self.finalize(v)

  var newManifestFile = ""
  var s: LevelDbStatus
  if self.descriptorLog == nil:

    newManifestFile = Leveldb.descriptorFileName(self.dbname, self.manifestFileNumber)
    edit.hasNextFileNumber = true
    edit.nextFileNumber = self.nextFileNumber
    s = self.env.newWritableFile(newManifestFile, addr self.descriptorFile)
    if s.ok:
      self.descriptorLog = ldbNew(LeveldbLogWriter)
      construct(self.descriptorLog[], self.descriptorFile)
      s = self.writeSnapshot(self.descriptorLog)

  block:
    mu[].unlock()

    if s.ok:
      var record = ""
      edit[].encodeTo(addr record)
      s = self.descriptorLog[].addRecord(ldbSlice(record))
      if s.ok:
        s = self.descriptorFile.sync()
      if not s.ok:
        Leveldb.log(self.options.infoLog, "MANIFEST write: %s\n", [fmtArg(s.toString())])

    if s.ok and newManifestFile.len != 0:
      s = Leveldb.setCurrentFile(self.env, self.dbname, self.manifestFileNumber)
    mu[].lock()

  if s.ok:
    self.appendVersion(v)
    self.logNumber = edit.logNumber
    self.prevLogNumber = edit.prevLogNumber
  else:
    destruct(v[])
    ldbDelete(v)
    if newManifestFile.len != 0:
      if self.descriptorLog != nil:
        destruct(self.descriptorLog[])
        ldbDelete(self.descriptorLog)
      if self.descriptorFile != nil:
        self.descriptorFile.destruct()
      self.descriptorLog = nil
      self.descriptorFile = nil
      discard self.env.deleteFile(newManifestFile)
  s

proc construct(self: var LeveldbVersionSetBuilder, vset: ptr LeveldbVersionSet, base: ptr LeveldbVersion) {.impl: "leveldbversionset_constructV2".} =
  self.vset = vset
  self.base = base
  self.base[].`ref`()

proc apply(self: var LeveldbVersionSetBuilder, edit: ptr LeveldbVersionEdit) {.impl: "leveldbversionset_apply".} =
  for i in 0 ..< edit.compactPointers.len:
    let level = edit.compactPointers[i][0]
    self.vset.compactPointer[level] = ldbToString(edit.compactPointers[i][1].encode())

  for item in edit.deletedFiles:
    let level = item[0]
    let number = item[1]
    self.levels[level].deletedFiles.incl(number)

  for i in 0 ..< edit.newFiles.len:
    let level = edit.newFiles[i][0]
    let f = ldbNew(LeveldbFileMetaData)
    f[] = edit.newFiles[i][1]
    f.refs = 1

    f.allowedSeeks = cast[int32](uint32((f.fileSize div 16384) and 0xffffffff'u64))
    if f.allowedSeeks < 100:
      f.allowedSeeks = 100
    self.levels[level].deletedFiles.excl(f.number)

    let icmp = self.vset.icmp
    var pos = 0
    while pos < self.levels[level].addedFiles.len and not bySmallestKey(icmp, f, self.levels[level].addedFiles[pos]):
      inc pos
    if pos > 0 and not bySmallestKey(icmp, self.levels[level].addedFiles[pos - 1], f):
      discard
    else:
      self.levels[level].addedFiles.insert(f, pos)

proc saveTo(self: var LeveldbVersionSetBuilder, v: ptr LeveldbVersion) {.impl: "leveldbversionset_saveTo".} =
  let icmp = self.vset.icmp
  for level in 0 ..< ldbNumLevels:

    let baseLen = self.base.files[level].len
    var baseIter = 0
    for addedFile in self.levels[level].addedFiles:

      var lo = baseIter
      var hi = baseLen
      while lo < hi:
        let mid = lo + (hi - lo) div 2
        if bySmallestKey(icmp, addedFile, self.base.files[level][mid]):
          hi = mid
        else:
          lo = mid + 1
      while baseIter != lo:
        self.maybeAddFile(v, int32(level), self.base.files[level][baseIter])
        inc baseIter
      self.maybeAddFile(v, int32(level), addedFile)

    while baseIter != baseLen:
      self.maybeAddFile(v, int32(level), self.base.files[level][baseIter])
      inc baseIter

proc destruct(self: var LeveldbVersionSetBuilder) {.impl: "leveldbversionset_destructV2".} =
  for level in 0 ..< ldbNumLevels:
    let toUnref = self.levels[level].addedFiles
    self.levels[level].addedFiles.setLen(0)
    for f in toUnref:
      dec f.refs
      if f.refs <= 0:
        ldbDelete(f)
  self.base[].unref()

proc finalize(self: var LeveldbVersionSet, v: ptr LeveldbVersion) {.impl: "leveldbversionset_finalize".} =
  var bestLevel = -1'i32
  var bestScore = -1.0
  for level in 0 ..< ldbNumLevels - 1:
    var score: float64
    if level == 0:

      score = float64(v.files[level].len) / float64(kL0CompactionTrigger)
    else:

      let levelBytes = cast[uint64](totalFileSize(v.files[level]))
      score = float64(levelBytes) / maxBytesForLevel(int32(level))
    if score > bestScore:
      bestLevel = int32(level)
      bestScore = score
  v.compactionLevel = bestLevel
  v.compactionScore = bestScore

proc writeSnapshot(self: var LeveldbVersionSet, log: ptr LeveldbLogWriter): LevelDbStatus {.impl: "leveldbversionset_writeSnapshot".} =
  var edit: LeveldbVersionEdit
  edit.clear()
  edit.hasComparator = true
  edit.comparator = $self.icmp.userComparator.name()

  for level in 0 ..< ldbNumLevels:
    if self.compactPointer[level].len != 0:
      var key: LeveldbInternalKey
      key.decodeFrom(ldbSlice(self.compactPointer[level]))
      edit.compactPointers.add((int32(level), key))

  for level in 0 ..< ldbNumLevels:
    for f in self.current.files[level]:
      edit.addFile(int32(level), f.number, f.fileSize, f.smallest, f.largest)
  var record = ""
  edit.encodeTo(addr record)
  result = log[].addRecord(ldbSlice(record))
  destruct(edit)

proc recover(self: var LeveldbVersionSet, saveManifest: ptr bool): LevelDbStatus {.impl: "leveldbversionset_recover".} =
  var current = ""
  var s = Leveldb.readFileToString(self.env, Leveldb.currentFileName(self.dbname), addr current)
  if not s.ok:
    return s
  if current.len == 0 or current[^1] != '\n':
    return statusCorruption(ldbSlice("CURRENT file does not end with newline"))
  current.setLen(current.len - 1)
  let dscname = self.dbname & "/" & current
  var file: LeveldbSequentialFile
  s = self.env.newSequentialFile(dscname, addr file)
  if not s.ok:
    return s
  var haveLogNumber = false
  var havePrevLogNumber = false
  var haveNextFile = false
  var haveLastSequence = false
  var nextFile = 0'u64
  var lastSequence = 0'u64
  var logNumber = 0'u64
  var prevLogNumber = 0'u64
  var builder: LeveldbVersionSetBuilder
  construct(builder, addr self, self.current)
  block:
    let reporter = LeveldbVersionSetLogReporter()
    reporter.status = addr s
    var reader: LeveldbLogReader
    construct(reader, file, reporter, true, 0)
    var record = LeveldbSlice()
    var scratch = ""
    while reader.readRecord(addr record, addr scratch) and s.ok:
      var edit: LeveldbVersionEdit
      edit.clear()
      s = edit.decodeFrom(record)
      if s.ok:
        if edit.hasComparator and edit.comparator != $self.icmp.userComparator.name():
          s = statusInvalidArgument(edit.comparator & " does not match existing comparator ", $self.icmp.userComparator.name())
      if s.ok:
        builder.apply(addr edit)
      if edit.hasLogNumber:
        logNumber = edit.logNumber
        haveLogNumber = true
      if edit.hasPrevLogNumber:
        prevLogNumber = edit.prevLogNumber
        havePrevLogNumber = true
      if edit.hasNextFileNumber:
        nextFile = edit.nextFileNumber
        haveNextFile = true
      if edit.hasLastSequence:
        lastSequence = edit.lastSequence
        haveLastSequence = true
      destruct(edit)
    destruct(reader)
  if file != nil:
    file.destruct()
  file = nil
  if s.ok:
    if not haveNextFile:
      s = statusCorruption(ldbSlice("no meta-nextfile entry in descriptor"))
    elif not haveLogNumber:
      s = statusCorruption(ldbSlice("no meta-lognumber entry in descriptor"))
    elif not haveLastSequence:
      s = statusCorruption(ldbSlice("no last-sequence-number entry in descriptor"))
    if not havePrevLogNumber:
      prevLogNumber = 0
    self.markFileNumberUsed(prevLogNumber)
    self.markFileNumberUsed(logNumber)
  if s.ok:
    let v = newVersion(addr self)
    builder.saveTo(v)

    self.finalize(v)
    self.appendVersion(v)
    self.manifestFileNumber = nextFile
    self.nextFileNumber = nextFile + 1
    self.lastSequence = lastSequence
    self.logNumber = logNumber
    self.prevLogNumber = prevLogNumber

    if self.reuseManifest(dscname, current):
      discard
    else:
      saveManifest[] = true
  destruct(builder)
  s

proc markFileNumberUsed(self: var LeveldbVersionSet, number: uint64) {.impl: "leveldbversionset_markFileNumberUsed".} =
  if self.nextFileNumber <= number:
    self.nextFileNumber = number + 1

proc reuseManifest(self: var LeveldbVersionSet, dscname: string, dscbase: string): bool {.impl: "leveldbversionset_reuseManifest".} =
  if not self.options.reuseLogs:
    return false
  var manifestType: LeveldbFileType
  var manifestNumber: uint64
  var manifestSize = 0'u64
  if not isTrue(Leveldb.parseFileName(dscbase, addr manifestNumber, addr manifestType)) or
      manifestType != ldbDescriptorFile or
      not self.env.getFileSize(dscname, addr manifestSize).ok or

      manifestSize >= kTargetFileSize:
    return false
  let r = self.env.newAppendableFile(dscname, addr self.descriptorFile)
  if not r.ok:
    Leveldb.log(self.options.infoLog, "Reuse MANIFEST: %s\n", [fmtArg(r.toString())])
    return false
  Leveldb.log(self.options.infoLog, "Reusing MANIFEST %s\n", [fmtArg(dscname)])
  self.descriptorLog = ldbNew(LeveldbLogWriter)
  construct(self.descriptorLog[], self.descriptorFile, manifestSize)
  self.manifestFileNumber = manifestNumber
  true

proc numLevelFiles(self: LeveldbVersionSet, level: int32): int32 {.impl: "leveldbversionset_numLevelFiles".} =
  int32(self.current.files[level].len)

proc levelSummary(self: LeveldbVersionSet, scratch: ptr LeveldbVersionSetLevelSummaryStorage): cstring {.impl: "leveldbversionset_levelSummary".} =
  let c = self.current
  let text = Util.format("files[ %d %d %d %d %d %d %d ]", [
    fmtArg(int32(c.files[0].len)), fmtArg(int32(c.files[1].len)), fmtArg(int32(c.files[2].len)),
    fmtArg(int32(c.files[3].len)), fmtArg(int32(c.files[4].len)), fmtArg(int32(c.files[5].len)),
    fmtArg(int32(c.files[6].len))])
  let n = min(text.len, 99)
  for i in 0 ..< n:
    scratch.buffer[i] = text[i]
  scratch.buffer[n] = '\0'
  cast[cstring](addr scratch.buffer[0])

proc approximateOffsetOf(self: var LeveldbVersionSet, v: ptr LeveldbVersion, ikey: LeveldbInternalKey): uint64 {.impl: "leveldbversionset_approximateOffsetOf".} =
  var res = 0'u64
  for level in 0 ..< ldbNumLevels:
    for i in 0 ..< v.files[level].len:
      let f = v.files[level][i]
      if icmpCompare(self.icmp, f.largest, ikey) <= 0:

        res += f.fileSize
      elif icmpCompare(self.icmp, f.smallest, ikey) > 0:

        if level > 0:

          break
      else:

        var tableptr: ptr LeveldbTable
        let iter = self.tableCache[].newIterator(ldbReadOptions(),
          f.number, f.fileSize, addr tableptr)
        if tableptr != nil:
          res += tableptr[].approximateOffsetOf(ikey.encode())
        if iter != nil:
          iter.destruct()
  res

proc addLiveFiles(self: var LeveldbVersionSet, live: ptr SortedSet[uint64]) {.impl: "leveldbversionset_addLiveFiles".} =
  var v = self.dummyVersions.next
  while v != addr self.dummyVersions:
    for level in 0 ..< ldbNumLevels:
      for f in v.files[level]:
        live[].incl(f.number)
    v = v.next

proc numLevelBytes(self: LeveldbVersionSet, level: int32): int64 {.impl: "leveldbversionset_numLevelBytes".} =
  totalFileSize(self.current.files[level])

proc maxNextLevelOverlappingBytes(self: var LeveldbVersionSet): int64 {.impl: "leveldbversionset_maxNextLevelOverlappingBytes".} =
  var res = 0'i64
  var overlaps: seq[ptr LeveldbFileMetaData]
  for level in 1 ..< ldbNumLevels - 1:
    for i in 0 ..< self.current.files[level].len:
      let f = self.current.files[level][i]
      self.current[].getOverlappingInputs(int32(level + 1), addr f.smallest, addr f.largest, addr overlaps)
      let sum = totalFileSize(overlaps)
      if sum > res:
        res = sum
  res

proc getRange(self: var LeveldbVersionSet, inputs: seq[ptr LeveldbFileMetaData], smallest: ptr LeveldbInternalKey, largest: ptr LeveldbInternalKey) {.impl: "leveldbversionset_getRange".} =
  smallest.rep.setLen(0)
  largest.rep.setLen(0)
  for i in 0 ..< inputs.len:
    let f = inputs[i]
    if i == 0:
      smallest[] = f.smallest
      largest[] = f.largest
    else:
      if icmpCompare(self.icmp, f.smallest, smallest[]) < 0:
        smallest[] = f.smallest
      if icmpCompare(self.icmp, f.largest, largest[]) > 0:
        largest[] = f.largest

proc getRange2(self: var LeveldbVersionSet, inputs1: seq[ptr LeveldbFileMetaData], inputs2: seq[ptr LeveldbFileMetaData], smallest: ptr LeveldbInternalKey, largest: ptr LeveldbInternalKey) {.impl: "leveldbversionset_getRange2".} =
  var all = inputs1
  all.add inputs2
  self.getRange(all, smallest, largest)

proc makeInputIterator(self: var LeveldbVersionSet, c: ptr LeveldbCompaction): LeveldbIterator {.impl: "leveldbversionset_makeInputIterator".} =
  var options = ldbReadOptions()
  options.verifyChecksums = self.options.paranoidChecks
  options.fillCache = false

  let space = if c.level == 0: c.inputs[0].len + 1 else: 2
  var list = newSeq[LeveldbIterator](space)
  var num = 0
  for which in 0 ..< 2:
    if c.inputs[which].len != 0:
      if c.level + int32(which) == 0:
        for f in c.inputs[which]:
          list[num] = self.tableCache[].newIterator(options, f.number, f.fileSize, nil)
          inc num
      else:

        list[num] = Leveldb.newTwoLevelIterator(newLevelFileNumIterator(self.icmp, addr c.inputs[which]),
          getFileIteratorCb, self.tableCache, options)
        inc num
  Leveldb.newMergingIterator(self.icmp, cast[ptr UncheckedArray[LeveldbIterator]](addr list[0]), int32(num))

proc pickCompaction(self: var LeveldbVersionSet): ptr LeveldbCompaction {.impl: "leveldbversionset_pickCompaction".} =
  var c: ptr LeveldbCompaction
  var level: int32

  let sizeCompaction = not (self.current.compactionScore < 1.0)
  let seekCompaction = self.current.fileToCompact != nil
  if sizeCompaction:
    level = self.current.compactionLevel
    c = ldbNew(LeveldbCompaction)
    construct(c[], level)

    for i in 0 ..< self.current.files[level].len:
      let f = self.current.files[level][i]
      if self.compactPointer[level].len == 0 or
          cast[int32](self.icmp.compare(f.largest.encode(), ldbSlice(self.compactPointer[level]))) > 0:
        c.inputs[0].add f
        break
    if c.inputs[0].len == 0:

      c.inputs[0].add self.current.files[level][0]
  elif seekCompaction:
    level = self.current.fileToCompactLevel
    c = ldbNew(LeveldbCompaction)
    construct(c[], level)
    c.inputs[0].add self.current.fileToCompact
  else:
    return nil
  c.inputVersion = self.current
  c.inputVersion[].`ref`()

  if level == 0:
    var smallest, largest: LeveldbInternalKey
    self.getRange(c.inputs[0], addr smallest, addr largest)

    self.current[].getOverlappingInputs(0, addr smallest, addr largest, addr c.inputs[0])
  self.setupOtherInputs(c)
  c

proc setupOtherInputs(self: var LeveldbVersionSet, c: ptr LeveldbCompaction) {.impl: "leveldbversionset_setupOtherInputs".} =
  let level = c.level
  var smallest, largest: LeveldbInternalKey
  self.getRange(c.inputs[0], addr smallest, addr largest)
  self.current[].getOverlappingInputs(level + 1, addr smallest, addr largest, addr c.inputs[1])

  var allStart, allLimit: LeveldbInternalKey
  self.getRange2(c.inputs[0], c.inputs[1], addr allStart, addr allLimit)

  if c.inputs[1].len != 0:
    var expanded0: seq[ptr LeveldbFileMetaData]
    self.current[].getOverlappingInputs(level, addr allStart, addr allLimit, addr expanded0)
    let inputs0Size = totalFileSize(c.inputs[0])
    let inputs1Size = totalFileSize(c.inputs[1])
    let expanded0Size = totalFileSize(expanded0)
    if expanded0.len > c.inputs[0].len and
        inputs1Size + expanded0Size < kExpandedCompactionByteSizeLimit:
      var newStart, newLimit: LeveldbInternalKey
      self.getRange(expanded0, addr newStart, addr newLimit)
      var expanded1: seq[ptr LeveldbFileMetaData]
      self.current[].getOverlappingInputs(level + 1, addr newStart, addr newLimit, addr expanded1)
      if expanded1.len == c.inputs[1].len:
        Leveldb.log(self.options.infoLog,
          "Expanding@%d %d+%d (%ld+%ld bytes) to %d+%d (%ld+%ld bytes)\n", [
          fmtArg(level), fmtArg(int32(c.inputs[0].len)), fmtArg(int32(c.inputs[1].len)),
          fmtArg(cast[int32](uint32(cast[uint64](inputs0Size) and 0xffffffff'u64))),
          fmtArg(cast[int32](uint32(cast[uint64](inputs1Size) and 0xffffffff'u64))),
          fmtArg(int32(expanded0.len)), fmtArg(int32(expanded1.len)),
          fmtArg(cast[int32](uint32(cast[uint64](expanded0Size) and 0xffffffff'u64))),
          fmtArg(cast[int32](uint32(cast[uint64](inputs1Size) and 0xffffffff'u64)))])
        smallest = newStart
        largest = newLimit
        c.inputs[0] = expanded0
        c.inputs[1] = expanded1
        self.getRange2(c.inputs[0], c.inputs[1], addr allStart, addr allLimit)

  if level + 2 < ldbNumLevels:
    self.current[].getOverlappingInputs(level + 2, addr allStart, addr allLimit, addr c.grandparents)

  self.compactPointer[level] = ldbToString(largest.encode())
  c.edit.compactPointers.add((level, largest))

proc compactRange(self: var LeveldbVersionSet, level: int32, begin: ptr LeveldbInternalKey, `end`: ptr LeveldbInternalKey): ptr LeveldbCompaction {.impl: "leveldbversionset_compactRange".} =
  var inputs: seq[ptr LeveldbFileMetaData]
  self.current[].getOverlappingInputs(level, begin, `end`, addr inputs)
  if inputs.len == 0:
    return nil

  if level > 0:
    let limit = uint64(kTargetFileSize)
    var total = 0'u64
    for i in 0 ..< inputs.len:
      let s = inputs[i].fileSize
      total += s
      if total >= limit:
        inputs.setLen(i + 1)
        break
  let c = ldbNew(LeveldbCompaction)
  construct(c[], level)
  c.inputVersion = self.current
  c.inputVersion[].`ref`()
  c.inputs[0] = inputs
  self.setupOtherInputs(c)
  c

proc maybeAddFile(self: var LeveldbVersionSetBuilder, v: ptr LeveldbVersion, level: int32, f: ptr LeveldbFileMetaData) {.impl: "leveldbversionset_maybeAddFile".} =
  if f.number in self.levels[level].deletedFiles:
    discard
  else:
    inc f.refs
    v.files[level].add f

proc destruct(self: LeveldbVersionSetLogReporter) {.impl: "leveldbversionset_destructV3".} = discard

proc corruption(self: LeveldbVersionSetLogReporter, bytes: uint32, s: LevelDbStatus) {.impl: "leveldbversionset_corruption".} =
  if self.status[].ok:
    self.status[] = s
