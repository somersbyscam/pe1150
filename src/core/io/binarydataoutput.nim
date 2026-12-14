import api

proc destruct(self: BinaryDataOutput) {.impl: "binarydataoutput_destruct".} =
  discard

proc writeString(self: BinaryDataOutput, v: string) {.impl: "binarydataoutput_writeString".} =
  self.stream.writeString(v)

proc writeLongString(self: BinaryDataOutput, v: string) {.impl: "binarydataoutput_writeLongString".} =
  self.stream.writeString(v)

proc writeFloat(self: BinaryDataOutput, v: float32) {.impl: "binarydataoutput_writeFloat".} =
  self.stream.writeFloat(v)

proc writeDouble(self: BinaryDataOutput, v: float64) {.impl: "binarydataoutput_writeDouble".} =
  self.stream.writeDouble(v)

proc writeByte(self: BinaryDataOutput, v: int8) {.impl: "binarydataoutput_writeByte".} =
  self.stream.writeByte(cast[uint8](v))

proc writeShort(self: BinaryDataOutput, v: int16) {.impl: "binarydataoutput_writeShort".} =
  self.stream.writeSignedShort(v)

proc writeInt(self: BinaryDataOutput, v: int32) {.impl: "binarydataoutput_writeInt".} =
  self.stream.writeVarInt(v)

proc writeLongLong(self: BinaryDataOutput, v: int64) {.impl: "binarydataoutput_writeLongLong".} =
  self.stream.writeVarInt64(v)

proc writeBytes(self: BinaryDataOutput, src: pointer, n: uint32) {.impl: "binarydataoutput_writeBytes".} =
  self.stream.write(src, n)
