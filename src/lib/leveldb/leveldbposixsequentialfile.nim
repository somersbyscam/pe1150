import api
import statushelpers

proc destruct(self: LeveldbPosixSequentialFile) {.impl: "leveldbposixsequentialfile_destruct".} =
  discard stdioFclose(self.file)
  LeveldbSequentialFile_destruct(self)

proc read(self: LeveldbPosixSequentialFile, n: uint32, res: ptr LeveldbSlice, scratch: ptr char): LevelDbStatus {.impl: "leveldbposixsequentialfile_read".} =
  let r = stdioFread(scratch, 1, n, self.file)
  res[] = ldbSlice(cast[LeveldbBuf](scratch), r)
  if r < n:
    if stdioFeof(self.file) != 0:
      discard
    else:
      result = posixError(self.filename, libcErrno())

proc skip(self: LeveldbPosixSequentialFile, n: uint64): LevelDbStatus {.impl: "leveldbposixsequentialfile_skip".} =
  if stdioFseek(self.file, cast[int32](uint32(n and 0xffffffff'u64)), 1) != 0:
    return posixError(self.filename, libcErrno())
