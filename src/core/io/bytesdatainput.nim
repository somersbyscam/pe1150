import api

proc readFloat(self: BytesDataInput): float32 {.impl: "bytesdatainput_readFloat".} =
  discard self.readBytes(addr result, 4)

proc readDouble(self: BytesDataInput): float64 {.impl: "bytesdatainput_readDouble".} =
  discard self.readBytes(addr result, 8)

proc readByte(self: BytesDataInput): int8 {.impl: "bytesdatainput_readByte".} =
  discard self.readBytes(addr result, 1)

proc readShort(self: BytesDataInput): int16 {.impl: "bytesdatainput_readShort".} =
  discard self.readBytes(addr result, 2)

proc readInt(self: BytesDataInput): int32 {.impl: "bytesdatainput_readInt".} =
  discard self.readBytes(addr result, 4)

proc readLongLong(self: BytesDataInput): int64 {.impl: "bytesdatainput_readLongLong".} =
  discard self.readBytes(addr result, 8)

proc readLongString(self: BytesDataInput): string {.impl: "bytesdatainput_readLongString".} =
  let n = self.readInt()
  if n >= 1 and n <= self.numBytesLeft():
    result = newString(int(n))
    discard self.readBytes(addr result[0], uint32(n))

proc readString(self: BytesDataInput): string {.impl: "bytesdatainput_readString".} =
  let len = self.readShort()
  if len >= 1:
    let n = if len == 0x7fff: 0x7ffe else: int(len)
    if n > int(self.numBytesLeft()): return
    result = newString(n)
    discard self.readBytes(addr result[0], uint32(n))

proc destruct(self: BytesDataInput) {.impl: "bytesdatainput_destruct".} =
  discard
