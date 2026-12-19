import api

proc construct(self: ReadOnlyBinaryStream, data: sink string) {.impl: "readonlybinarystream_construct".} =
  self.readPos = 0
  self.ownedBuffer = data
  self.buffer = addr self.ownedBuffer

proc construct(self: ReadOnlyBinaryStream, data: var string, copy: bool) {.impl: "readonlybinarystream_constructV2".} =
  self.readPos = 0
  if copy:
    self.ownedBuffer = data
    self.buffer = addr self.ownedBuffer
  else:
    self.ownedBuffer = ""
    self.buffer = addr data

proc read(self: ReadOnlyBinaryStream, dst: pointer, n: uint32): bool {.impl: "readonlybinarystream_read".} =
  if n == 0:
    return true
  let pos = self.readPos
  let size = uint32(self.buffer[].len)
  let stop = pos + n
  if stop >= pos and stop <= size:
    copyMem(dst, addr self.buffer[][int(pos)], int(n))
    self.readPos = stop
    return true
  zeroMem(dst, int(n))
  if size > pos:
    copyMem(dst, addr self.buffer[][int(pos)], int(size - pos))
    self.readPos = size
  false

proc getBool(self: ReadOnlyBinaryStream): bool {.impl: "readonlybinarystream_getBool".} =
  var b: uint8
  discard self.read(addr b, 1)
  b != 0

proc getByte(self: ReadOnlyBinaryStream): uint8 {.impl: "readonlybinarystream_getByte".} =
  discard self.read(addr result, 1)

proc getSignedShort(self: ReadOnlyBinaryStream): int16 {.impl: "readonlybinarystream_getSignedShort".} =
  discard self.read(addr result, 2)

proc getUnsignedShort(self: ReadOnlyBinaryStream): uint16 {.impl: "readonlybinarystream_getUnsignedShort".} =
  discard self.read(addr result, 2)

proc getSignedBigEndianInt(self: ReadOnlyBinaryStream): int32 {.impl: "readonlybinarystream_getSignedBigEndianInt".} =
  var v: uint32
  discard self.read(addr v, 4)
  cast[int32]((v shr 24) or ((v and 0xff0000'u32) shr 8) or ((v and 0xff00'u32) shl 8) or (v shl 24))

proc getSignedInt(self: ReadOnlyBinaryStream): int32 {.impl: "readonlybinarystream_getSignedInt".} =
  discard self.read(addr result, 4)

proc getUnsignedInt(self: ReadOnlyBinaryStream): uint32 {.impl: "readonlybinarystream_getUnsignedInt".} =
  discard self.read(addr result, 4)

proc getSignedInt64(self: ReadOnlyBinaryStream): int64 {.impl: "readonlybinarystream_getSignedInt64".} =
  discard self.read(addr result, 8)

proc getUnsignedInt64(self: ReadOnlyBinaryStream): uint64 {.impl: "readonlybinarystream_getUnsignedInt64".} =
  discard self.read(addr result, 8)

proc getDouble(self: ReadOnlyBinaryStream): float64 {.impl: "readonlybinarystream_getDouble".} =
  discard self.read(addr result, 8)

proc getFloat(self: ReadOnlyBinaryStream): float32 {.impl: "readonlybinarystream_getFloat".} =
  discard self.read(addr result, 4)

proc rawVarInt(self: ReadOnlyBinaryStream): uint32 =
  var shift = 0'u8
  var b: uint8
  while true:
    discard self.read(addr b, 1)
    result = result or (uint32(b and 0x7f) shl (shift and 0x1f))
    shift += 7
    if (b and 0x80) == 0:
      break

proc rawVarInt64(self: ReadOnlyBinaryStream): uint64 =
  var shift = 0'u8
  var b: uint8
  while true:
    discard self.read(addr b, 1)
    result = result or (uint64(b and 0x7f) shl (shift and 0x3f))
    shift += 7
    if (b and 0x80) == 0:
      break

func unZigZag(v: uint64): int64 =
  cast[int64]((v shr 1) xor (0'u64 - (v and 1)))

proc getFixedFloat(self: ReadOnlyBinaryStream, multiplier: float64): float32 {.impl: "readonlybinarystream_getFixedFloat".} =
  float32(float64(unZigZag(self.rawVarInt64())) / multiplier)

proc getVarInt64(self: ReadOnlyBinaryStream): int64 {.impl: "readonlybinarystream_getVarInt64".} =
  unZigZag(self.rawVarInt64())

proc getNormalizedFloat(self: ReadOnlyBinaryStream): float32 {.impl: "readonlybinarystream_getNormalizedFloat".} =
  float32(float64(unZigZag(self.rawVarInt64())) * 4.656612875245797e-10'f64)

proc getVarInt(self: ReadOnlyBinaryStream): int32 {.impl: "readonlybinarystream_getVarInt".} =
  let v = self.rawVarInt()
  cast[int32]((v shr 1) xor (0'u32 - (v and 1)))

proc getUnsignedVarInt(self: ReadOnlyBinaryStream): uint32 {.impl: "readonlybinarystream_getUnsignedVarInt".} =
  self.rawVarInt()

proc getUnsignedVarInt64(self: ReadOnlyBinaryStream): uint64 {.impl: "readonlybinarystream_getUnsignedVarInt64".} =
  self.rawVarInt64()

proc getString(self: ReadOnlyBinaryStream): string {.impl: "readonlybinarystream_getString".} =
  let n = self.rawVarInt()
  # a length beyond the remaining bytes cannot be real
  if n > 0x3ffffffc'u32 or n > uint32(self.buffer[].len) - self.readPos:
    self.readPos = uint32(self.buffer[].len)
  elif n != 0:
    result = newString(int(n))
    discard self.read(addr result[0], n)

proc destruct(self: ReadOnlyBinaryStream) {.impl: "readonlybinarystream_destruct".} =
  discard
