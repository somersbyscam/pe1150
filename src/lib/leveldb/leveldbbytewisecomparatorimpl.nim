import api

proc destruct(self: LeveldbBytewiseComparatorImpl) {.impl: "leveldbbytewisecomparatorimpl_destruct".} =
  discard

proc compare(self: LeveldbBytewiseComparatorImpl, a0: LeveldbSlice, a1: LeveldbSlice): int32 {.impl: "leveldbbytewisecomparatorimpl_compare".} =
  ldbCompare(a0, a1)

proc name(self: LeveldbBytewiseComparatorImpl): cstring {.impl: "leveldbbytewisecomparatorimpl_name".} =
  "leveldb.BytewiseComparator"

proc findShortestSeparator(self: LeveldbBytewiseComparatorImpl, a0: ptr string, a1: LeveldbSlice) {.impl: "leveldbbytewisecomparatorimpl_findShortestSeparator".} =
  let minLength = if uint32(a0[].len) < a1.size: uint32(a0[].len) else: a1.size
  var diffIndex = 0'u32
  while diffIndex < minLength and byte(a0[][int(diffIndex)]) == a1.data[diffIndex]:
    inc diffIndex
  if diffIndex < minLength:
    let diffByte = byte(a0[][int(diffIndex)])
    if diffByte < 0xff'u8 and int(diffByte) + 1 < int(a1.data[diffIndex]):
      a0[][int(diffIndex)] = char(diffByte + 1)
      a0[].setLen(int(diffIndex) + 1)

proc findShortSuccessor(self: LeveldbBytewiseComparatorImpl, a0: ptr string) {.impl: "leveldbbytewisecomparatorimpl_findShortSuccessor".} =
  let n = a0[].len
  for i in 0 ..< n:
    let b = byte(a0[][i])
    if b != 0xff'u8:
      a0[][i] = char(b + 1)
      a0[].setLen(i + 1)
      return
