import api
import statushelpers

const
  kMaxGrandParentOverlapBytes = 10'i64 * 2 * 1048576
  kMaxMemCompactLevel = 2

proc matchEntry(arg: pointer, level: int32, f: ptr LeveldbFileMetaData): bool {.nimcall, raises: [].} =
  LeveldbVersionState.match(arg, level, f)

proc saveValueCb(arg: pointer, ikey: LeveldbSlice, v: LeveldbSlice) {.nimcall, raises: [].} =
  Leveldb.saveValue(arg, ikey, v)

proc getFileIteratorCb(arg: pointer, options: LeveldbReadOptions, fileValue: LeveldbSlice): LeveldbIterator {.nimcall, raises: [].} =
  Leveldb.getFileIterator(arg, options, fileValue)

proc newestFirstLess(a, b: ptr LeveldbFileMetaData): bool =
  Leveldb.newestFirst(a, b)

proc destruct(self: var LeveldbVersion) {.impl: "leveldbversion_destruct".} =
  self.prev.next = self.next
  self.next.prev = self.prev

  for level in 0 ..< ldbNumLevels:
    for i in 0 ..< self.files[level].len:
      let f = self.files[level][i]
      dec f.refs
      if f.refs <= 0:
        ldbDelete(f)

proc newConcatenatingIterator(self: var LeveldbVersion, options: LeveldbReadOptions, level: int32): LeveldbIterator {.impl: "leveldbversion_newConcatenatingIterator".} =
  Leveldb.newTwoLevelIterator(newLevelFileNumIterator(self.vset.icmp, addr self.files[level]),
    getFileIteratorCb, self.vset.tableCache, options)

proc addIterators(self: var LeveldbVersion, options: LeveldbReadOptions, iters: ptr seq[LeveldbIterator]) {.impl: "leveldbversion_addIterators".} =
  for i in 0 ..< self.files[0].len:
    iters[].add self.vset.tableCache[].newIterator(options, self.files[0][i].number, self.files[0][i].fileSize, nil)

  for level in 1 ..< ldbNumLevels:
    if self.files[level].len != 0:
      iters[].add self.newConcatenatingIterator(options, int32(level))

proc forEachOverlapping(self: var LeveldbVersion, userKey: LeveldbSlice, internalKey: LeveldbSlice, arg: pointer, fn: LeveldbVersionOverlapFunc) {.impl: "leveldbversion_forEachOverlapping".} =
  let ucmp = self.vset.icmp.userComparator

  var tmp: seq[ptr LeveldbFileMetaData]
  for i in 0 ..< self.files[0].len:
    let f = self.files[0][i]
    if cast[int32](ucmp.compare(userKey, f.smallest.userKey())) >= 0 and
        cast[int32](ucmp.compare(userKey, f.largest.userKey())) <= 0:
      tmp.add f
  if tmp.len != 0:
    stdSort(tmp, newestFirstLess)
    for i in 0 ..< tmp.len:
      if not fn(arg, 0, tmp[i]):
        return

  for level in 1 ..< ldbNumLevels:
    let numFiles = uint32(self.files[level].len)
    if numFiles == 0:
      continue

    let index = uint32(Leveldb.findFile(self.vset.icmp, self.files[level], internalKey))
    if index < numFiles:
      let f = self.files[level][index]
      if cast[int32](ucmp.compare(userKey, f.smallest.userKey())) < 0:
        discard
      else:
        if not fn(arg, int32(level), f):
          return

proc get(self: var LeveldbVersion, options: LeveldbReadOptions, k: LeveldbLookupKey, value: ptr string, stats: ptr LeveldbVersionGetStats): LevelDbStatus {.impl: "leveldbversion_get".} =
  let ikey = ldbInternalKey(k)
  let userKey = ldbUserKey(k)
  let ucmp = self.vset.icmp.userComparator
  var s: LevelDbStatus
  stats.seekFile = nil
  stats.seekFileLevel = -1
  var lastFileRead: ptr LeveldbFileMetaData = nil
  var lastFileReadLevel = -1'i32

  var tmp: seq[ptr LeveldbFileMetaData]
  for level in 0 ..< ldbNumLevels:
    var numFiles = uint32(self.files[level].len)
    if numFiles == 0:
      continue

    var files: seq[ptr LeveldbFileMetaData]
    if level == 0:

      for i in 0 ..< int(numFiles):
        let f = self.files[level][i]
        if cast[int32](ucmp.compare(userKey, f.smallest.userKey())) >= 0 and
            cast[int32](ucmp.compare(userKey, f.largest.userKey())) <= 0:
          tmp.add f
      if tmp.len == 0:
        continue
      stdSort(tmp, newestFirstLess)
      files = tmp
      numFiles = uint32(tmp.len)
    else:

      let index = uint32(Leveldb.findFile(self.vset.icmp, self.files[level], ikey))
      if index >= numFiles:
        numFiles = 0
      else:
        let tmp2 = self.files[level][index]
        if cast[int32](ucmp.compare(userKey, tmp2.smallest.userKey())) < 0:

          numFiles = 0
        else:
          files = @[tmp2]
          numFiles = 1
    for i in 0 ..< int(numFiles):
      if lastFileRead != nil and stats.seekFile == nil:

        stats.seekFile = lastFileRead
        stats.seekFileLevel = lastFileReadLevel
      let f = files[i]
      lastFileRead = f
      lastFileReadLevel = int32(level)
      var saver: LeveldbVersionSaver
      saver.state = 0
      saver.ucmp = ucmp
      saver.userKey = userKey
      saver.value = value
      s = self.vset.tableCache[].get(options, f.number, f.fileSize, ikey, addr saver, saveValueCb)
      if not s.ok:
        return s
      case saver.state
      of 0:
        discard
      of 1:
        return s
      of 2:
        s = statusNotFound(LeveldbSlice())
        return s
      of 3:
        s = statusCorruption(ldbSlice("corrupted key for "), userKey)
        return s
      else:
        discard
  statusNotFound(LeveldbSlice())

proc updateStats(self: var LeveldbVersion, stats: LeveldbVersionGetStats): bool {.impl: "leveldbversion_updateStats".} =
  let f = stats.seekFile
  if f != nil:
    dec f.allowedSeeks
    if f.allowedSeeks <= 0 and self.fileToCompact == nil:
      self.fileToCompact = f
      self.fileToCompactLevel = stats.seekFileLevel
      return true
  false

proc recordReadSample(self: var LeveldbVersion, internalKey: LeveldbSlice): bool {.impl: "leveldbversion_recordReadSample".} =
  var ikey: LeveldbParsedInternalKey
  if not ldbParseInternalKey(internalKey, ikey):
    return false
  var state: LeveldbVersionState
  state.matches = 0
  self.forEachOverlapping(ikey.userKey, internalKey, addr state, matchEntry)

  if state.matches >= 2:

    return self.updateStats(state.stats)
  false

proc match(T: typedesc[LeveldbVersionState], arg: pointer, level: int32, f: ptr LeveldbFileMetaData): bool {.impl: "leveldbversion_match".} =
  let state = cast[ptr LeveldbVersionState](arg)
  inc state.matches
  if state.matches == 1:

    state.stats.seekFile = f
    state.stats.seekFileLevel = level

  state.matches < 2

proc `ref`(self: var LeveldbVersion) {.impl: "leveldbversion_ref".} =
  inc self.refs

proc unref(self: var LeveldbVersion) {.impl: "leveldbversion_unref".} =
  dec self.refs
  if self.refs == 0:
    let p = addr self
    destruct(p[])
    ldbDelete(p)

proc overlapInLevel(self: var LeveldbVersion, level: int32, smallestUserKey: ptr LeveldbSlice, largestUserKey: ptr LeveldbSlice): bool {.impl: "leveldbversion_overlapInLevel".} =
  isTrue(Leveldb.someFileOverlapsRange(self.vset.icmp, level > 0, self.files[level], smallestUserKey, largestUserKey))

proc pickLevelForMemTableOutput(self: var LeveldbVersion, smallestUserKey: LeveldbSlice, largestUserKey: LeveldbSlice): int32 {.impl: "leveldbversion_pickLevelForMemTableOutput".} =
  var level = 0'i32
  var smallest = smallestUserKey
  var largest = largestUserKey
  if not self.overlapInLevel(0, addr smallest, addr largest):

    var start, limit: LeveldbInternalKey
    setInternalKey(start, smallestUserKey, ldbMaxSequenceNumber, ldbValueTypeForSeek)
    setInternalKey(limit, largestUserKey, 0, ldbTypeDeletion)
    var overlaps: seq[ptr LeveldbFileMetaData]
    while level < kMaxMemCompactLevel:
      if self.overlapInLevel(level + 1, addr smallest, addr largest):
        break
      if level + 2 < ldbNumLevels:

        self.getOverlappingInputs(level + 2, addr start, addr limit, addr overlaps)
        let sum = totalFileSize(overlaps)
        if sum > kMaxGrandParentOverlapBytes:
          break
      inc level
  level

proc getOverlappingInputs(self: var LeveldbVersion, level: int32, begin: ptr LeveldbInternalKey, `end`: ptr LeveldbInternalKey, inputs: ptr seq[ptr LeveldbFileMetaData]) {.impl: "leveldbversion_getOverlappingInputs".} =
  inputs[].setLen(0)
  var userBegin = LeveldbSlice()
  var userEnd = LeveldbSlice()
  if begin != nil:
    userBegin = begin[].userKey()
  if `end` != nil:
    userEnd = `end`[].userKey()
  let userCmp = self.vset.icmp.userComparator
  var i = 0
  while i < self.files[level].len:
    let f = self.files[level][i]
    inc i
    let fileStart = f.smallest.userKey()
    let fileLimit = f.largest.userKey()
    if begin != nil and cast[int32](userCmp.compare(fileLimit, userBegin)) < 0:
      discard
    elif `end` != nil and cast[int32](userCmp.compare(fileStart, userEnd)) > 0:
      discard
    else:
      inputs[].add f
      if level == 0:

        if begin != nil and cast[int32](userCmp.compare(fileStart, userBegin)) < 0:
          userBegin = fileStart
          inputs[].setLen(0)
          i = 0
        elif `end` != nil and cast[int32](userCmp.compare(fileLimit, userEnd)) > 0:
          userEnd = fileLimit
          inputs[].setLen(0)
          i = 0

proc debugString(self: LeveldbVersion): string {.impl: "leveldbversion_debugString".} =
  var r = ""
  for level in 0 ..< ldbNumLevels:

    r.add "--- level "
    Leveldb.appendNumberTo(addr r, uint64(level))
    r.add " ---\n"
    for f in self.files[level]:
      r.add ' '
      Leveldb.appendNumberTo(addr r, f.number)
      r.add ':'
      Leveldb.appendNumberTo(addr r, f.fileSize)
      r.add "["
      r.add f.smallest.debugString()
      r.add " .. "
      r.add f.largest.debugString()
      r.add "]\n"
  r

proc destruct(self: LeveldbVersionLevelFileNumIterator) {.impl: "leveldbversion_destructV2".} =
  LeveldbIterator_destruct(self)

proc valid(self: LeveldbVersionLevelFileNumIterator): bool {.impl: "leveldbversion_valid".} =
  self.index < uint32(self.flist[].len)

proc seekToFirst(self: LeveldbVersionLevelFileNumIterator) {.impl: "leveldbversion_seekToFirst".} =
  self.index = 0

proc seekToLast(self: LeveldbVersionLevelFileNumIterator) {.impl: "leveldbversion_seekToLast".} =
  self.index = if self.flist[].len == 0: 0'u32 else: uint32(self.flist[].len - 1)

proc seek(self: LeveldbVersionLevelFileNumIterator, target: LeveldbSlice) {.impl: "leveldbversion_seek".} =
  self.index = uint32(Leveldb.findFile(self.icmp, self.flist[], target))

proc next(self: LeveldbVersionLevelFileNumIterator) {.impl: "leveldbversion_next".} =
  inc self.index

proc prev(self: LeveldbVersionLevelFileNumIterator) {.impl: "leveldbversion_prev".} =
  if self.index == 0:
    self.index = uint32(self.flist[].len)
  else:
    dec self.index

proc key(self: LeveldbVersionLevelFileNumIterator): LeveldbSlice {.impl: "leveldbversion_key".} =
  self.flist[][self.index].largest.encode()

proc value(self: LeveldbVersionLevelFileNumIterator): LeveldbSlice {.impl: "leveldbversion_value".} =
  Leveldb.encodeFixed64(cast[LeveldbBuf](addr self.valueBuf[0]), self.flist[][self.index].number)
  Leveldb.encodeFixed64(cast[LeveldbBuf](addr self.valueBuf[8]), self.flist[][self.index].fileSize)
  ldbSlice(cast[LeveldbBuf](addr self.valueBuf[0]), 16)

proc status(self: LeveldbVersionLevelFileNumIterator): LevelDbStatus {.impl: "leveldbversion_status".} =
  LevelDbStatus()
