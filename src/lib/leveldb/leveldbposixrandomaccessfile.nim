import api
import statushelpers

proc destruct(self: LeveldbPosixRandomAccessFile) {.impl: "leveldbposixrandomaccessfile_destruct".} =
  discard libcClose(self.fd)
  LeveldbRandomAccessFile_destruct(self)

proc read(self: LeveldbPosixRandomAccessFile, offset: uint64, n: uint32, res: ptr LeveldbSlice, scratch: ptr char): LevelDbStatus {.impl: "leveldbposixrandomaccessfile_read".} =
  let r = posixPread(self.fd, scratch, n, cast[int32](uint32(offset and 0xffffffff'u64)))
  res[] = ldbSlice(cast[LeveldbBuf](scratch), if r < 0: 0'u32 else: uint32(r))
  if r < 0:
    result = posixError(self.filename, libcErrno())
