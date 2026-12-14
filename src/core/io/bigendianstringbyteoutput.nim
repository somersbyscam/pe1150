import api

proc destruct(self: BigEndianStringByteOutput) {.impl: "bigendianstringbyteoutput_destruct".} =
  discard

proc writeFloat(self: BigEndianStringByteOutput, v: float32) {.impl: "bigendianstringbyteoutput_writeFloat".} =
  let u = cast[uint32](v)
  for shift in countdown(24, 0, 8):
    self.writeByte(cast[int8](uint8((u shr shift) and 0xff)))

proc writeDouble(self: BigEndianStringByteOutput, v: float64) {.impl: "bigendianstringbyteoutput_writeDouble".} =
  let u = cast[uint64](v)
  for shift in countdown(56, 0, 8):
    self.writeByte(cast[int8](uint8((u shr shift) and 0xff)))

proc writeShort(self: BigEndianStringByteOutput, v: int16) {.impl: "bigendianstringbyteoutput_writeShort".} =
  let u = cast[uint16](v)
  self.writeByte(cast[int8](uint8(u shr 8)))
  self.writeByte(cast[int8](uint8(u and 0xff)))

proc writeInt(self: BigEndianStringByteOutput, v: int32) {.impl: "bigendianstringbyteoutput_writeInt".} =
  let u = cast[uint32](v)
  for shift in countdown(24, 0, 8):
    self.writeByte(cast[int8](uint8((u shr shift) and 0xff)))

proc writeLongLong(self: BigEndianStringByteOutput, v: int64) {.impl: "bigendianstringbyteoutput_writeLongLong".} =
  let u = cast[uint64](v)
  for shift in countdown(56, 0, 8):
    self.writeByte(cast[int8](uint8((u shr shift) and 0xff)))
