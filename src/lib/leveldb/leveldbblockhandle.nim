import api

proc encodeTo(self: LeveldbBlockHandle, a0: ptr string) {.impl: "leveldbblockhandle_encodeTo".} =
  Leveldb.putVarint64(a0, self.offset)
  Leveldb.putVarint64(a0, self.size)

proc decodeFrom(self: var LeveldbBlockHandle, a0: ptr LeveldbSlice): LevelDbStatus {.impl: "leveldbblockhandle_decodeFrom".} =
  if Leveldb.getVarint64(a0, addr self.offset) and Leveldb.getVarint64(a0, addr self.size):
    return LevelDbStatus()
  ldbMakeStatus(ldbStatusCorruption, "bad block handle")
