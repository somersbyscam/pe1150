import api

proc put(self: BinaryStream, src: pointer, n: int) =
  if n > 0:
    let old = self.data[].len
    self.data[].setLen(old + n)
    copyMem(addr self.data[][old], src, n)

proc putVarInt(self: BinaryStream, v: uint32) =
  var v = v
  while true:
    var b = uint8(v and 0xff)
    v = v shr 7
    if v == 0: b = b and 0x7f
    else: b = b or 0x80
    self.put(addr b, 1)
    if v == 0:
      break

proc putVarInt64(self: BinaryStream, v: uint64) =
  var v = v
  while true:
    var b = uint8(v and 0xff)
    v = v shr 7
    if v == 0: b = b and 0x7f
    else: b = b or 0x80
    self.put(addr b, 1)
    if v == 0:
      break

func zigZag(v: int64): uint64 =
  (cast[uint64](v) shl 1) xor cast[uint64](v shr 63)

proc construct(self: BinaryStream) {.impl: "binarystream_construct".} =
  self.readPos = 0
  self.ownedBuffer = ""
  self.buffer = addr self.ownedData
  self.ownedData = ""
  self.data = addr self.ownedData

proc construct(self: BinaryStream, data: sink string) {.impl: "binarystream_constructV2".} =
  self.readPos = 0
  self.ownedBuffer = ""
  self.buffer = addr self.ownedData
  self.ownedData = data
  self.data = addr self.ownedData

proc construct(self: BinaryStream, data: var string, copy: bool) {.impl: "binarystream_constructV3".} =
  self.readPos = 0
  self.ownedBuffer = ""
  if copy:
    self.ownedData = data
    self.buffer = addr self.ownedData
    self.data = addr self.ownedData
  else:
    self.ownedData = ""
    self.buffer = addr data
    self.data = addr data

proc construct2(self: BinaryStream, data: string) {.impl: "binarystream_construct2".} =
  self.readPos = 0
  self.ownedBuffer = ""
  self.buffer = addr self.ownedData
  self.ownedData = data
  self.data = addr self.ownedData

proc reserve(self: BinaryStream, n: uint32) {.impl: "binarystream_reserve".} =
  let old = self.data[].len
  if int(n) > old:
    self.data[].setLen(int(n))
    self.data[].setLen(old)

proc reset(self: BinaryStream) {.impl: "binarystream_reset".} =
  self.data[].setLen(0)
  self.readPos = 0

proc getAndReleaseData(self: BinaryStream): string {.impl: "binarystream_getAndReleaseData".} =
  result = move(self.data[])
  self.data[] = ""
  self.readPos = 0

proc write(self: BinaryStream, src: pointer, n: uint32) {.impl: "binarystream_write".} =
  self.put(src, int(n))

proc writeBool(self: BinaryStream, v: bool) {.impl: "binarystream_writeBool".} =
  var b = uint8(v)
  self.put(addr b, 1)

proc writeByte(self: BinaryStream, v: uint8) {.impl: "binarystream_writeByte".} =
  var b = v
  self.put(addr b, 1)

proc writeSignedShort(self: BinaryStream, v: int16) {.impl: "binarystream_writeSignedShort".} =
  var b = v
  self.put(addr b, 2)

proc writeUnsignedShort(self: BinaryStream, v: uint16) {.impl: "binarystream_writeUnsignedShort".} =
  var b = v
  self.put(addr b, 2)

proc writeSignedBigEndianInt(self: BinaryStream, v: int32) {.impl: "binarystream_writeSignedBigEndianInt".} =
  let u = cast[uint32](v)
  var b = (u shr 24) or ((u and 0xff0000'u32) shr 8) or ((u and 0xff00'u32) shl 8) or (u shl 24)
  self.put(addr b, 4)

proc writeSignedInt(self: BinaryStream, v: int32) {.impl: "binarystream_writeSignedInt".} =
  var b = v
  self.put(addr b, 4)

proc writeUnsignedInt(self: BinaryStream, v: uint32) {.impl: "binarystream_writeUnsignedInt".} =
  var b = v
  self.put(addr b, 4)

proc writeSignedInt64(self: BinaryStream, v: int64) {.impl: "binarystream_writeSignedInt64".} =
  var b = v
  self.put(addr b, 8)

proc writeUnsignedInt64(self: BinaryStream, v: uint64) {.impl: "binarystream_writeUnsignedInt64".} =
  var b = v
  self.put(addr b, 8)

proc writeDouble(self: BinaryStream, v: float64) {.impl: "binarystream_writeDouble".} =
  var b = v
  self.put(addr b, 8)

proc writeFloat(self: BinaryStream, v: float32) {.impl: "binarystream_writeFloat".} =
  var b = v
  self.put(addr b, 4)

proc writeFixedFloat(self: BinaryStream, v: float32, multiplier: float64) {.impl: "binarystream_writeFixedFloat".} =
  self.putVarInt64(zigZag(ftoi64(float64(v) * multiplier)))

proc writeVarInt64(self: BinaryStream, v: int64) {.impl: "binarystream_writeVarInt64".} =
  self.putVarInt64(zigZag(v))

proc writeNormalizedFloat(self: BinaryStream, v: float32) {.impl: "binarystream_writeNormalizedFloat".} =
  self.putVarInt64(zigZag(ftoi64(float64(v) * 2147483647.0'f64)))

proc writeVarInt(self: BinaryStream, v: int32) {.impl: "binarystream_writeVarInt".} =
  self.putVarInt((cast[uint32](v) shl 1) xor cast[uint32](v shr 31))

proc writeUnsignedVarInt(self: BinaryStream, v: uint32) {.impl: "binarystream_writeUnsignedVarInt".} =
  self.putVarInt(v)

proc writeUnsignedVarInt64(self: BinaryStream, v: uint64) {.impl: "binarystream_writeUnsignedVarInt64".} =
  self.putVarInt64(v)

proc writeString(self: BinaryStream, v: string) {.impl: "binarystream_writeString".} =
  self.putVarInt(uint32(v.len))
  if v.len != 0:
    self.put(unsafeAddr v[0], v.len)

proc writeStream(self: BinaryStream, other: BinaryStream) {.impl: "binarystream_writeStream".} =
  let size = other.buffer[].len
  let pos = int(other.readPos)
  if size > pos:
    self.put(addr other.buffer[][pos], size - pos)
  other.readPos = uint32(size)

proc destruct(self: BinaryStream) {.impl: "binarystream_destruct".} =
  discard
