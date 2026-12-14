import api

proc destruct(self: ResourcePackClientResponsePacket) {.impl: "resourcepackclientresponsepacket_destruct".} =
  discard

proc getId(self: ResourcePackClientResponsePacket): int32 {.impl: "resourcepackclientresponsepacket_getId".} =
  8

proc getName(self: ResourcePackClientResponsePacket): string {.impl: "resourcepackclientresponsepacket_getName".} =
  "ResourcePackClientResponsePacket"

proc write(self: ResourcePackClientResponsePacket, stream: BinaryStream) {.impl: "resourcepackclientresponsepacket_write".} =
  stream.writeByte(self.response)
  stream.writeUnsignedShort(uint16(self.packIds.len and 0xffff))
  if self.packIds.len != 0:
    for id in self.packIds:
      stream.writeString(id)

proc read(self: ResourcePackClientResponsePacket, stream: BinaryStream) {.impl: "resourcepackclientresponsepacket_read".} =
  self.response = stream.getByte()
  self.packIds.clear()
  let n = int(stream.getUnsignedShort())
  var i = 0
  while i < n:
    self.packIds.incl stream.getString()
    inc i

proc handle(self: ResourcePackClientResponsePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "resourcepackclientresponsepacket_handle".} =
  callback.handle(source, self)
