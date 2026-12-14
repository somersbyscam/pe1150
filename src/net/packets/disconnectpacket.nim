import api

proc destruct(self: DisconnectPacket) {.impl: "disconnectpacket_destruct".} =
  discard

proc getId(self: DisconnectPacket): int32 {.impl: "disconnectpacket_getId".} =
  5

proc getName(self: DisconnectPacket): string {.impl: "disconnectpacket_getName".} =
  "DisconnectPacket"

proc write(self: DisconnectPacket, stream: BinaryStream) {.impl: "disconnectpacket_write".} =
  stream.writeBool(self.hideDisconnectionMessage)
  if not self.hideDisconnectionMessage:
    stream.writeString(self.message)

proc read(self: DisconnectPacket, stream: BinaryStream) {.impl: "disconnectpacket_read".} =
  self.hideDisconnectionMessage = stream.getBool()
  if not self.hideDisconnectionMessage:
    self.message = stream.getString()

proc handle(self: DisconnectPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "disconnectpacket_handle".} =
  callback.handle(source, self)
