import api

proc getInternalKey(input: ptr LeveldbSlice, dst: var LeveldbInternalKey): bool =
  var str: LeveldbSlice
  if Leveldb.getLengthPrefixedSlice(input, addr str):
    dst.rep = ldbToString(str)
    return true
  false

proc getLevel(input: ptr LeveldbSlice, level: var int32): bool =
  var v: uint32
  if Leveldb.getVarint32(input, addr v) and v < uint32(ldbNumLevels):
    level = int32(v)
    return true
  false

proc destruct(self: var LeveldbVersionEdit) {.impl: "leveldbversionedit_destruct".} =
  self = LeveldbVersionEdit()

proc addFile(self: var LeveldbVersionEdit, a0: int32, a1: uint64, a2: uint64, a3: LeveldbInternalKey, a4: LeveldbInternalKey) {.impl: "leveldbversionedit_addFile".} =
  var f = ldbFileMetaData()
  f.number = a1
  f.fileSize = a2
  f.smallest = a3
  f.largest = a4
  self.newFiles.add (a0, f)

proc clear(self: var LeveldbVersionEdit) {.impl: "leveldbversionedit_clear".} =
  self.comparator.setLen(0)
  self.logNumber = 0
  self.prevLogNumber = 0
  self.lastSequence = 0
  self.nextFileNumber = 0
  self.hasComparator = false
  self.hasLogNumber = false
  self.hasPrevLogNumber = false
  self.hasNextFileNumber = false
  self.hasLastSequence = false
  self.deletedFiles.clear()
  self.newFiles.setLen(0)

proc encodeTo(self: LeveldbVersionEdit, a0: ptr string) {.impl: "leveldbversionedit_encodeTo".} =
  if self.hasComparator:
    Leveldb.putVarint32(a0, 1)
    Leveldb.putLengthPrefixedSlice(a0, ldbSlice(self.comparator))
  if self.hasLogNumber:
    Leveldb.putVarint32(a0, 2)
    Leveldb.putVarint64(a0, self.logNumber)
  if self.hasPrevLogNumber:
    Leveldb.putVarint32(a0, 9)
    Leveldb.putVarint64(a0, self.prevLogNumber)
  if self.hasNextFileNumber:
    Leveldb.putVarint32(a0, 3)
    Leveldb.putVarint64(a0, self.nextFileNumber)
  if self.hasLastSequence:
    Leveldb.putVarint32(a0, 4)
    Leveldb.putVarint64(a0, self.lastSequence)
  for i in 0 ..< self.compactPointers.len:
    Leveldb.putVarint32(a0, 5)
    Leveldb.putVarint32(a0, uint32(self.compactPointers[i][0]))
    Leveldb.putLengthPrefixedSlice(a0, ldbSlice(self.compactPointers[i][1].rep))
  for item in self.deletedFiles:
    Leveldb.putVarint32(a0, 6)
    Leveldb.putVarint32(a0, uint32(item[0]))
    Leveldb.putVarint64(a0, item[1])
  for i in 0 ..< self.newFiles.len:
    let f = addr self.newFiles[i][1]
    Leveldb.putVarint32(a0, 7)
    Leveldb.putVarint32(a0, uint32(self.newFiles[i][0]))
    Leveldb.putVarint64(a0, f.number)
    Leveldb.putVarint64(a0, f.fileSize)
    Leveldb.putLengthPrefixedSlice(a0, ldbSlice(f.smallest.rep))
    Leveldb.putLengthPrefixedSlice(a0, ldbSlice(f.largest.rep))

proc decodeFrom(self: var LeveldbVersionEdit, a0: LeveldbSlice): LevelDbStatus {.impl: "leveldbversionedit_decodeFrom".} =
  self.clear()
  var input = a0
  var msg = ""
  var tag: uint32
  var level: int32
  var number: uint64
  var f = ldbFileMetaData()
  var str: LeveldbSlice
  var key: LeveldbInternalKey
  while msg.len == 0 and Leveldb.getVarint32(addr input, addr tag):
    case tag
    of 1:
      if Leveldb.getLengthPrefixedSlice(addr input, addr str):
        self.comparator = ldbToString(str)
        self.hasComparator = true
      else:
        msg = "comparator name"
    of 2:
      if Leveldb.getVarint64(addr input, addr self.logNumber):
        self.hasLogNumber = true
      else:
        msg = "log number"
    of 9:
      if Leveldb.getVarint64(addr input, addr self.prevLogNumber):
        self.hasPrevLogNumber = true
      else:
        msg = "previous log number"
    of 3:
      if Leveldb.getVarint64(addr input, addr self.nextFileNumber):
        self.hasNextFileNumber = true
      else:
        msg = "next file number"
    of 4:
      if Leveldb.getVarint64(addr input, addr self.lastSequence):
        self.hasLastSequence = true
      else:
        msg = "last sequence number"
    of 5:
      if getLevel(addr input, level) and getInternalKey(addr input, key):
        self.compactPointers.add (level, key)
      else:
        msg = "compaction pointer"
    of 6:
      if getLevel(addr input, level) and Leveldb.getVarint64(addr input, addr number):
        self.deletedFiles.incl (level, number)
      else:
        msg = "deleted file"
    of 7:
      if getLevel(addr input, level) and Leveldb.getVarint64(addr input, addr f.number) and
          Leveldb.getVarint64(addr input, addr f.fileSize) and getInternalKey(addr input, f.smallest) and
          getInternalKey(addr input, f.largest):
        self.newFiles.add (level, f)
      else:
        msg = "new-file entry"
    else:
      msg = "unknown tag"
  if msg.len == 0 and input.size != 0:
    msg = "invalid tag"
  if msg.len != 0:
    result = ldbMakeStatus(ldbStatusCorruption, "VersionEdit", msg)

proc debugString(self: LeveldbVersionEdit): string {.impl: "leveldbversionedit_debugString".} =
  var r = ""
  r.add "VersionEdit {"
  if self.hasComparator:
    r.add "\n  Comparator: "
    r.add self.comparator
  if self.hasLogNumber:
    r.add "\n  LogNumber: "
    Leveldb.appendNumberTo(addr r, self.logNumber)
  if self.hasPrevLogNumber:
    r.add "\n  PrevLogNumber: "
    Leveldb.appendNumberTo(addr r, self.prevLogNumber)
  if self.hasNextFileNumber:
    r.add "\n  NextFile: "
    Leveldb.appendNumberTo(addr r, self.nextFileNumber)
  if self.hasLastSequence:
    r.add "\n  LastSeq: "
    Leveldb.appendNumberTo(addr r, self.lastSequence)
  for i in 0 ..< self.compactPointers.len:
    r.add "\n  CompactPointer: "
    Leveldb.appendNumberTo(addr r, uint64(cast[uint32](self.compactPointers[i][0])))
    r.add " "
    r.add self.compactPointers[i][1].debugString()
  for item in self.deletedFiles:
    r.add "\n  DeleteFile: "
    Leveldb.appendNumberTo(addr r, uint64(cast[uint32](item[0])))
    r.add " "
    Leveldb.appendNumberTo(addr r, item[1])
  for i in 0 ..< self.newFiles.len:
    let f = addr self.newFiles[i][1]
    r.add "\n  AddFile: "
    Leveldb.appendNumberTo(addr r, uint64(cast[uint32](self.newFiles[i][0])))
    r.add " "
    Leveldb.appendNumberTo(addr r, f.number)
    r.add " "
    Leveldb.appendNumberTo(addr r, f.fileSize)
    r.add " "
    r.add f.smallest.debugString()
    r.add " .. "
    r.add f.largest.debugString()
  r.add "\n}\n"
  r
