import api

proc destruct(self: ServerToClientHandshakePacket) {.impl: "servertoclienthandshakepacket_destruct".} =
  discard

proc getId(self: ServerToClientHandshakePacket): int32 {.impl: "servertoclienthandshakepacket_getId".} =
  3

proc getName(self: ServerToClientHandshakePacket): string {.impl: "servertoclienthandshakepacket_getName".} =
  "ServerToClientHandshakePacket"

proc write(self: ServerToClientHandshakePacket, stream: BinaryStream) {.impl: "servertoclienthandshakepacket_write".} =
  stream.writeString(self.serverPublicKey)
  stream.writeString(self.serverToken)

proc read(self: ServerToClientHandshakePacket, stream: BinaryStream) {.impl: "servertoclienthandshakepacket_read".} =
  self.serverPublicKey = stream.getString()
  self.serverToken = stream.getString()

proc handle(self: ServerToClientHandshakePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "servertoclienthandshakepacket_handle".} =
  callback.handle(source, self)
