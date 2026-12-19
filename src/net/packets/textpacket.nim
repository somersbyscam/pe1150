import api
from serialize import getListCount

proc createRaw(T: typedesc[TextPacket], message: string): TextPacket {.impl: "textpacket_createRaw".} =
  newTextPacket(TextPacketType(0), "", message, @[])

proc destruct(self: TextPacket) {.impl: "textpacket_destruct".} =
  discard

proc construct(self: TextPacket, textType: TextPacketType, source: string, message: string, parameters: seq[string]) {.impl: "textpacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.textType = uint8(int32(textType))
  self.source = source
  self.message = message
  self.parameters = parameters

proc getId(self: TextPacket): int32 {.impl: "textpacket_getId".} =
  9

proc getName(self: TextPacket): string {.impl: "textpacket_getName".} =
  "TextPacket"

proc write(self: TextPacket, stream: BinaryStream) {.impl: "textpacket_write".} =
  stream.writeByte(self.textType)
  let t = uint32(self.textType)
  if t < 8:
    if ((0x31'u32 shr t) and 1) == 0:
      if ((0xc2'u32 shr t) and 1) == 0:
        stream.writeString(self.message)
        stream.writeUnsignedVarInt(uint32(self.parameters.len))
        for p in self.parameters:
          stream.writeString(p)
        return
      stream.writeString(self.source)
    stream.writeString(self.message)

proc read(self: TextPacket, stream: BinaryStream) {.impl: "textpacket_read".} =
  self.textType = stream.getByte()
  let t = uint32(self.textType)
  if t < 8:
    if ((0xca'u32 shr t) and 1) == 0:
      if ((0x31'u32 shr t) and 1) == 0:
        self.message = stream.getString()
        var n = stream.getListCount()
        while n != 0:
          self.parameters.add stream.getString()
          dec n
        return
      self.message = stream.getString()
    else:

      self.source = stream.getString()
      self.message = stream.getString()

proc handle(self: TextPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "textpacket_handle".} =
  callback.handle(source, self)

proc createTranslated(T: typedesc[TextPacket], message: string, parameters: seq[string]): TextPacket {.impl: "textpacket_createTranslated".} =
  newTextPacket(TextPacketType(2), "", message, parameters)

proc createSystemMessage(T: typedesc[TextPacket], message: string): TextPacket {.impl: "textpacket_createSystemMessage".} =
  newTextPacket(TextPacketType(5), "", message, @[])
