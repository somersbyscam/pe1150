import api

proc destruct(self: StringByteInput) {.impl: "stringbyteinput_destruct".} =
  discard

proc readBytes(self: StringByteInput, dst: pointer, n: uint32): bool {.impl: "stringbyteinput_readBytes".} =
  if int(self.idx) == self.buffer[].len:
    return false
  var count = cast[uint32](self.numBytesLeft())
  if n < count:
    count = n
  if count > 0:
    copyMem(dst, addr self.buffer[][int(self.idx)], int(count))
  self.idx = self.idx +% cast[int32](count)
  true

proc numBytesLeft(self: StringByteInput): int32 {.impl: "stringbyteinput_numBytesLeft".} =
  self.size -% self.idx
