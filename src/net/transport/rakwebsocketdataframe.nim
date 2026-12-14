import api

proc construct(self: RakWebSocketDataFrame) {.impl: "rakwebsocketdataframe_construct".} =
  construct(self.header)
  construct(self.payload)
  self.remaining = 0
  self.closeCode = 0
  self.lengthBytes = 0
  self.maskBytes = 4
  self.codeBytes = 2
  self.parseState = 0

proc destruct(self: RakWebSocketDataFrame) {.impl: "rakwebsocketdataframe_destruct".} =
  destruct(self.payload)

proc getHeader(self: RakWebSocketDataFrame): RakWebSocketDataFrameHeader {.impl: "rakwebsocketdataframe_getHeader".} =
  self.header

proc getPayload(self: RakWebSocketDataFrame): ptr RakBitStream {.impl: "rakwebsocketdataframe_getPayload".} =
  addr self.payload

proc getPayloadAsString(self: RakWebSocketDataFrame): string {.impl: "rakwebsocketdataframe_getPayloadAsString".} =
  let size = (self.payload.numberOfBitsUsed + 7) shr 3
  result = newString(int(size))
  if size != 0:
    copyMem(addr result[0], self.payload.data, int(size))

proc getMessageType(self: RakWebSocketDataFrame): uint8 {.impl: "rakwebsocketdataframe_getMessageType".} =
  let opCode = self.header.getOpCode()
  if opCode == 1:
    return 1
  uint8(ord(opCode == 2)) * 2

proc getCloseCode(self: RakWebSocketDataFrame): uint16 {.impl: "rakwebsocketdataframe_getCloseCode".} =
  self.closeCode

proc getParseState(self: RakWebSocketDataFrame): int32 {.impl: "rakwebsocketdataframe_getParseState".} =
  self.parseState

proc isControl(T: typedesc[RakWebSocketDataFrame], opCode: uint8): bool {.impl: "rakwebsocketdataframe_isControl".} =
  (opCode and 0xf8) == 8

proc isNonControl(T: typedesc[RakWebSocketDataFrame], opCode: uint8): bool {.impl: "rakwebsocketdataframe_isNonControl".} =
  uint8(opCode - 1) < 7

proc isUnsupported(T: typedesc[RakWebSocketDataFrame], opCode: uint8): bool {.impl: "rakwebsocketdataframe_isUnsupported".} =
  opCode > 10 or uint8(opCode - 3) < 5

proc isContinuation(T: typedesc[RakWebSocketDataFrame], opCode: uint8): bool {.impl: "rakwebsocketdataframe_isContinuation".} =
  opCode == 0

proc maskUnmaskData(T: typedesc[RakWebSocketDataFrame], data: ptr uint8, size: uint32, mask: uint32) {.impl: "rakwebsocketdataframe_maskUnmaskData".} =
  var i = 0'u32
  while i != size:
    let b = cast[ptr uint8](cast[uint](data) + uint(i))
    b[] = b[] xor uint8((mask shr ((3'u32 - (i and 3'u32)) * 8'u32)) and 0xff'u32)
    inc i

proc writeFrameToStream(T: typedesc[RakWebSocketDataFrame], stream: var RakBitStream, data: ptr uint8, size: uint32, opCode: OpCode, fin: bool, mask: uint32) {.impl: "rakwebsocketdataframe_writeFrameToStream".} =
  var lengthCode = 0x7e'u8
  if size < 0x7e:
    lengthCode = uint8(size and 0xff)
  elif size > 0xffff:
    lengthCode = 0x7f
  var header: RakWebSocketDataFrameHeader
  construct(header, fin, false, false, false, mask != 0, opCode, lengthCode)
  stream.writeAlignedBytes(cast[ptr uint8](addr header), 2)
  if lengthCode == 0x7f:
    var high = 0'u32
    var low = size
    stream.writeAlignedVar32(cast[cstring](addr high))
    stream.writeAlignedVar32(cast[cstring](addr low))
  elif lengthCode == 0x7e:
    var short = uint16(size and 0xffff)
    stream.writeAlignedVar16(cast[cstring](addr short))
  if mask == 0:
    stream.writeAlignedBytes(data, size)
  else:
    var key = mask
    stream.writeAlignedVar32(cast[cstring](addr key))
    let start = stream.numberOfBitsUsed
    stream.writeAlignedBytes(data, size)
    let base = cast[uint](stream.data) + uint((start + 7) shr 3)
    var keyCopy = mask
    var i = 0'u32
    while i != size:
      let b = cast[ptr uint8](base + uint(i))
      b[] = b[] xor cast[ptr uint8](cast[uint](addr keyCopy) + uint(not i and 3'u32))[]
      inc i
