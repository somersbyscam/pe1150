import api

proc encodeTo(self: LeveldbFooter, a0: ptr string) {.impl: "leveldbfooter_encodeTo".} =
  self.metaindexHandle.encodeTo(a0)
  self.indexHandle.encodeTo(a0)
  a0[].setLen(40)
  Leveldb.putFixed32(a0, uint32(ldbTableMagicNumber and 0xffffffff'u64))
  Leveldb.putFixed32(a0, uint32(ldbTableMagicNumber shr 32))

proc decodeFrom(self: var LeveldbFooter, a0: ptr LeveldbSlice): LevelDbStatus {.impl: "leveldbfooter_decodeFrom".} =
  let magicPtr = ldbAt(a0[].data, 40)
  let magicLo = ldbDecodeFixed32(magicPtr)
  let magicHi = ldbDecodeFixed32(ldbAt(magicPtr, 4))
  let magic = (uint64(magicHi) shl 32) or uint64(magicLo)
  if magic != ldbTableMagicNumber:
    return ldbMakeStatus(ldbStatusCorruption, "not an sstable (bad magic number)")
  result = self.metaindexHandle.decodeFrom(a0)
  if not result.failed:
    result = self.indexHandle.decodeFrom(a0)
  if not result.failed:
    let e = ldbAt(magicPtr, 8)
    a0[] = LeveldbSlice(data: e, size: uint32(ldbDiff(ldbAt(a0[].data, a0[].size), e)))
