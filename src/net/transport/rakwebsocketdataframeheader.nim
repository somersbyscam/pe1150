import api

proc construct(self: var RakWebSocketDataFrameHeader) {.impl: "rakwebsocketdataframeheader_construct".} =
  self.b0 = 0
  self.b1 = 0

proc construct(self: var RakWebSocketDataFrameHeader, fin: bool, rsv1: bool, rsv2: bool, rsv3: bool, mask: bool, opCode: OpCode, payloadLength: uint8) {.impl: "rakwebsocketdataframeheader_constructV2".} =
  self.b0 = (uint8(int32(opCode)) and 0xf) or (uint8(ord(rsv3)) shl 4) or (uint8(ord(rsv2)) shl 5) or (uint8(ord(fin)) shl 7) or (uint8(ord(rsv1)) shl 6)
  self.b1 = (payloadLength and 0x7f) or (uint8(ord(mask)) shl 7)

proc destruct(self: var RakWebSocketDataFrameHeader) {.impl: "rakwebsocketdataframeheader_destruct".} =
  discard

proc getFinBit(self: RakWebSocketDataFrameHeader): uint8 {.impl: "rakwebsocketdataframeheader_getFinBit".} =
  self.b0 and 0x80

proc getRSV1Bit(self: RakWebSocketDataFrameHeader): uint8 {.impl: "rakwebsocketdataframeheader_getRSV1Bit".} =
  self.b0 and 0x40

proc getRSV2Bit(self: RakWebSocketDataFrameHeader): uint8 {.impl: "rakwebsocketdataframeheader_getRSV2Bit".} =
  self.b0 and 0x20

proc getRSV3Bit(self: RakWebSocketDataFrameHeader): uint8 {.impl: "rakwebsocketdataframeheader_getRSV3Bit".} =
  self.b0 and 0x10

proc getOpCode(self: RakWebSocketDataFrameHeader): uint8 {.impl: "rakwebsocketdataframeheader_getOpCode".} =
  self.b0 and 0xf

proc getMaskBit(self: RakWebSocketDataFrameHeader): uint8 {.impl: "rakwebsocketdataframeheader_getMaskBit".} =
  self.b1 and 0x80

proc getPayloadLength(self: RakWebSocketDataFrameHeader): uint8 {.impl: "rakwebsocketdataframeheader_getPayloadLength".} =
  self.b1 and 0x7f
