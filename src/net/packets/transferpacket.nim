import api, serialize

proc destruct(self: TransferPacket) {.impl: "transferpacket_destruct".} =
  discard

proc getId(self: TransferPacket): int32 {.impl: "transferpacket_getId".} =
  86

proc getName(self: TransferPacket): string {.impl: "transferpacket_getName".} =
  "TransferPacket"

proc write(self: TransferPacket, stream: BinaryStream) {.impl: "transferpacket_write".} =
  stream.writeString(self.address)
  stream.writeUnsignedShort(self.port)

proc read(self: TransferPacket, stream: BinaryStream) {.impl: "transferpacket_read".} =
  self.address = stream.getString()
  self.port = stream.getUnsignedShort()

proc handle(self: TransferPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "transferpacket_handle".} =
  callback.handle(source, self)
