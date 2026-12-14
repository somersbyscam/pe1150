import api

proc readByte(self: BinaryDataInput): int8 {.impl: "binarydatainput_readByte".} =
  cast[int8](self.stream.getByte())

proc destruct(self: BinaryDataInput) {.impl: "binarydatainput_destruct".} =
  discard

proc readString(self: BinaryDataInput): string {.impl: "binarydatainput_readString".} =
  self.stream.getString()

proc readLongString(self: BinaryDataInput): string {.impl: "binarydatainput_readLongString".} =
  self.stream.getString()

proc readFloat(self: BinaryDataInput): float32 {.impl: "binarydatainput_readFloat".} =
  self.stream.getFloat()

proc readDouble(self: BinaryDataInput): float64 {.impl: "binarydatainput_readDouble".} =
  self.stream.getDouble()

proc readShort(self: BinaryDataInput): int16 {.impl: "binarydatainput_readShort".} =
  self.stream.getSignedShort()

proc readInt(self: BinaryDataInput): int32 {.impl: "binarydatainput_readInt".} =
  self.stream.getVarInt()

proc readLongLong(self: BinaryDataInput): int64 {.impl: "binarydatainput_readLongLong".} =
  self.stream.getVarInt64()

proc readBytes(self: BinaryDataInput, dst: pointer, n: uint32): bool {.impl: "binarydatainput_readBytes".} =
  self.stream.read(dst, n)

proc numBytesLeft(self: BinaryDataInput): int32 {.impl: "binarydatainput_numBytesLeft".} =
  int32(self.stream.buffer[].len) -% cast[int32](self.stream.readPos)
