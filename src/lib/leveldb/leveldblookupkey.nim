import api

proc construct(self: var LeveldbLookupKey, a0: LeveldbSlice, a1: uint64) {.impl: "leveldblookupkey_construct".} =
  let usize = a0.size
  let needed = usize + 13
  var dst: LeveldbBuf
  if needed <= 200:
    dst = cast[LeveldbBuf](addr self.space[0])
  else:
    dst = cast[LeveldbBuf](alloc(int(needed)))
  self.start = dst
  dst = Leveldb.encodeVarint32(dst, usize + 8)
  self.kstart = dst
  if usize != 0:
    copyMem(dst, a0.data, int(usize))
  dst = ldbAt(dst, usize)
  Leveldb.encodeFixed64(dst, ldbPackSequenceAndType(a1, ldbTypeValue))
  dst = ldbAt(dst, 8)
  self.endPtr = dst
