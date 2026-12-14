import api, serialize

proc destruct(self: LoginPacket) {.impl: "loginpacket_destruct".} =
  discard

proc getId(self: LoginPacket): int32 {.impl: "loginpacket_getId".} =
  1

proc getName(self: LoginPacket): string {.impl: "loginpacket_getName".} =
  "LoginPacket"

proc write(self: LoginPacket, stream: BinaryStream) {.impl: "loginpacket_write".} =
  stream.writeSignedBigEndianInt(self.protocolVersion)
  stream.writeByte(self.connectionType)
  stream.writeString(self.connectionRequest.toString())

proc read(self: LoginPacket, stream: BinaryStream) {.impl: "loginpacket_read".} =
  self.protocolVersion = stream.getSignedBigEndianInt()
  if self.protocolVersion == SharedConstants.NetworkProtocolVersion:
    self.connectionType = stream.getByte()
    let data = stream.getString()
    self.connectionRequest = newConnectionRequest(ConnectionRequest.fromString(data))
  else:
    stream.skipToEnd()

proc handle(self: LoginPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "loginpacket_handle".} =
  callback.handle(source, self)

proc disallowBatching(self: LoginPacket): bool {.impl: "loginpacket_disallowBatching".} =
  true
