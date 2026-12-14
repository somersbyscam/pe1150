import api

proc readShort(self: BigEndianStringByteInput): int16 {.impl: "bigendianstringbyteinput_readShort".} =
  discard self.readBigEndianBytes(addr result, 2)

proc destruct(self: BigEndianStringByteInput) {.impl: "bigendianstringbyteinput_destruct".} =
  discard

proc readFloat(self: BigEndianStringByteInput): float32 {.impl: "bigendianstringbyteinput_readFloat".} =
  discard self.readBigEndianBytes(addr result, 4)

proc readDouble(self: BigEndianStringByteInput): float64 {.impl: "bigendianstringbyteinput_readDouble".} =
  discard self.readBigEndianBytes(addr result, 8)

proc readInt(self: BigEndianStringByteInput): int32 {.impl: "bigendianstringbyteinput_readInt".} =
  discard self.readBigEndianBytes(addr result, 4)

proc readLongLong(self: BigEndianStringByteInput): int64 {.impl: "bigendianstringbyteinput_readLongLong".} =
  discard self.readBigEndianBytes(addr result, 8)

proc readBytes(self: BigEndianStringByteInput, dst: pointer, n: uint32): bool {.impl: "bigendianstringbyteinput_readBytes".} =
  if int(self.idx) == self.buffer[].len:
    return false
  var count = cast[uint32](self.numBytesLeft())
  if n < count:
    count = n
  if count > 0:
    copyMem(dst, addr self.buffer[][int(self.idx)], int(count))
  self.idx = self.idx +% cast[int32](count)
  true

proc readBigEndianBytes(self: BigEndianStringByteInput, dst: pointer, n: uint32): bool {.impl: "bigendianstringbyteinput_readBigEndianBytes".} =
  if int(self.idx) == self.buffer[].len:
    return false
  var count = cast[uint32](self.numBytesLeft())
  if n < count:
    count = n
  if count > 0:
    copyMem(dst, addr self.buffer[][int(self.idx)], int(count))
  self.idx = self.idx +% cast[int32](count)
  let bytes = cast[ptr UncheckedArray[uint8]](dst)
  var lo = 0
  var hi = int(n) - 1
  while lo <= hi:
    swap(bytes[lo], bytes[hi])
    inc lo
    dec hi
  true
