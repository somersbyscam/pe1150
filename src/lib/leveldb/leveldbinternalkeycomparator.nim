import api

proc name(self: LeveldbInternalKeyComparator): cstring {.impl: "leveldbinternalkeycomparator_name".} =
  "leveldb.InternalKeyComparator"

proc compare(self: LeveldbInternalKeyComparator, a0: LeveldbSlice, a1: LeveldbSlice): int32 {.impl: "leveldbinternalkeycomparator_compare".} =
  var r = self.userComparator.compare(ldbExtractUserKey(a0), ldbExtractUserKey(a1))
  if r == 0:
    let anum = ldbDecodeFixed64(ldbAt(a0.data, a0.size - 8))
    let bnum = ldbDecodeFixed64(ldbAt(a1.data, a1.size - 8))
    if anum > bnum:
      r = -1
    elif anum < bnum:
      r = 1
  r

proc findShortestSeparator(self: LeveldbInternalKeyComparator, a0: ptr string, a1: LeveldbSlice) {.impl: "leveldbinternalkeycomparator_findShortestSeparator".} =
  let userStart = LeveldbSlice(data: ldbSlice(a0[]).data, size: uint32(a0[].len) - 8)
  let userLimit = ldbExtractUserKey(a1)
  var tmp = newString(int(userStart.size))
  if userStart.size != 0:
    copyMem(addr tmp[0], userStart.data, int(userStart.size))
  self.userComparator.findShortestSeparator(addr tmp, userLimit)
  if uint32(tmp.len) < userStart.size and self.userComparator.compare(userStart, ldbSlice(tmp)) < 0:
    Leveldb.putFixed64(addr tmp, ldbPackSequenceAndType(ldbMaxSequenceNumber, ldbTypeValue))
    swap(a0[], tmp)

proc findShortSuccessor(self: LeveldbInternalKeyComparator, a0: ptr string) {.impl: "leveldbinternalkeycomparator_findShortSuccessor".} =
  let userKey = LeveldbSlice(data: ldbSlice(a0[]).data, size: uint32(a0[].len) - 8)
  var tmp = newString(int(userKey.size))
  if userKey.size != 0:
    copyMem(addr tmp[0], userKey.data, int(userKey.size))
  self.userComparator.findShortSuccessor(addr tmp)
  if uint32(tmp.len) < userKey.size and self.userComparator.compare(userKey, ldbSlice(tmp)) < 0:
    Leveldb.putFixed64(addr tmp, ldbPackSequenceAndType(ldbMaxSequenceNumber, ldbTypeValue))
    swap(a0[], tmp)

proc destruct(self: LeveldbInternalKeyComparator) {.impl: "leveldbinternalkeycomparator_destruct".} =
  LeveldbComparator_destruct(self)
