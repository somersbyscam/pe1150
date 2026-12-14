import api

proc destruct(self: SetTitlePacket) {.impl: "settitlepacket_destruct".} =
  discard

proc getId(self: SetTitlePacket): int32 {.impl: "settitlepacket_getId".} =
  89

proc getName(self: SetTitlePacket): string {.impl: "settitlepacket_getName".} =
  "SetTitlePacket"

proc write(self: SetTitlePacket, stream: BinaryStream) {.impl: "settitlepacket_write".} =
  stream.writeVarInt(self.titleType)
  stream.writeString(self.text)
  stream.writeVarInt(self.fadeInTime)
  stream.writeVarInt(self.stayTime)
  stream.writeVarInt(self.fadeOutTime)

proc read(self: SetTitlePacket, stream: BinaryStream) {.impl: "settitlepacket_read".} =
  self.titleType = stream.getVarInt()
  self.text = stream.getString()
  self.fadeInTime = stream.getVarInt()
  self.stayTime = stream.getVarInt()
  self.fadeOutTime = stream.getVarInt()

proc handle(self: SetTitlePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "settitlepacket_handle".} =
  callback.handle(source, self)
