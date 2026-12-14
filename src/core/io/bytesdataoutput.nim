import api

proc writeFloat(self: BytesDataOutput, v: float32) {.impl: "bytesdataoutput_writeFloat".} =
  var b = v
  self.writeBytes(addr b, 4)

proc writeDouble(self: BytesDataOutput, v: float64) {.impl: "bytesdataoutput_writeDouble".} =
  var b = v
  self.writeBytes(addr b, 8)

proc writeByte(self: BytesDataOutput, v: int8) {.impl: "bytesdataoutput_writeByte".} =
  var b = v
  self.writeBytes(addr b, 1)

proc writeShort(self: BytesDataOutput, v: int16) {.impl: "bytesdataoutput_writeShort".} =
  var b = v
  self.writeBytes(addr b, 2)

proc writeInt(self: BytesDataOutput, v: int32) {.impl: "bytesdataoutput_writeInt".} =
  var b = v
  self.writeBytes(addr b, 4)

proc writeLongLong(self: BytesDataOutput, v: int64) {.impl: "bytesdataoutput_writeLongLong".} =
  var b = v
  self.writeBytes(addr b, 8)

proc writeString(self: BytesDataOutput, v: string) {.impl: "bytesdataoutput_writeString".} =
  let n = v.len and 0x7fff
  self.writeShort(int16(n))
  self.writeBytes(cstring(v), uint32(n))

proc writeLongString(self: BytesDataOutput, v: string) {.impl: "bytesdataoutput_writeLongString".} =
  self.writeInt(int32(v.len))
  self.writeBytes(cstring(v), uint32(v.len))

proc destruct(self: BytesDataOutput) {.impl: "bytesdataoutput_destruct".} =
  discard
