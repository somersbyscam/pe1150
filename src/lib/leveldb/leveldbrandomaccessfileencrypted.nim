import api
import statushelpers

proc destruct(self: LeveldbRandomAccessFileEncrypted) {.impl: "leveldbrandomaccessfileencrypted_destruct".} =
  LeveldbRandomAccessFile_destruct(self)

proc read(self: LeveldbRandomAccessFileEncrypted, offset: uint64, n: uint32, res: ptr LeveldbSlice, scratch: ptr char): LevelDbStatus {.impl: "leveldbrandomaccessfileencrypted_read".} =
  let size = uint32(self.data.len)
  if offset < uint64(size):
    let start = uint32(offset)
    var count = size - start
    if count >= n:
      count = n
    if count != 0:
      copyMem(scratch, unsafeAddr self.data[int(start)], int(count))
    res[] = ldbSlice(cast[LeveldbBuf](scratch), count)
  else:
    result = statusIOError(ldbSlice(self.filename), ldbSlice("Offset > buffer size"))
