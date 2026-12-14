import api
import statushelpers

proc destruct(self: LeveldbPosixMmapReadableFile) {.impl: "leveldbposixmmapreadablefile_destruct".} =
  discard posixMunmap(self.mmappedRegion, self.length)
  self.limiter.mmapLimitMu.lock()
  self.limiter.mmapLimitAllowed += 1
  self.limiter.mmapLimitMu.unlock()
  LeveldbRandomAccessFile_destruct(self)

proc read(self: LeveldbPosixMmapReadableFile, offset: uint64, n: uint32, res: ptr LeveldbSlice, scratch: ptr char): LevelDbStatus {.impl: "leveldbposixmmapreadablefile_read".} =
  if offset + uint64(n) > uint64(self.length):
    res[] = LeveldbSlice()
    result = posixError(self.filename, 0x16)
  else:
    res[] = ldbSlice(cast[LeveldbBuf](cast[uint](self.mmappedRegion) + cast[uint](offset)), n)
