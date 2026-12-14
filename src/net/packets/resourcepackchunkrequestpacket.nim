import api

proc destruct(self: ResourcePackChunkRequestPacket) {.impl: "resourcepackchunkrequestpacket_destruct".} =
  discard

proc getId(self: ResourcePackChunkRequestPacket): int32 {.impl: "resourcepackchunkrequestpacket_getId".} =
  85

proc getName(self: ResourcePackChunkRequestPacket): string {.impl: "resourcepackchunkrequestpacket_getName".} =
  "ResourcePackChunkRequestPacket"

proc write(self: ResourcePackChunkRequestPacket, stream: BinaryStream) {.impl: "resourcepackchunkrequestpacket_write".} =
  stream.writeString(self.packId)
  stream.writeUnsignedInt(self.chunkIndex)

proc read(self: ResourcePackChunkRequestPacket, stream: BinaryStream) {.impl: "resourcepackchunkrequestpacket_read".} =
  self.packId = stream.getString()
  self.chunkIndex = stream.getUnsignedInt()

proc handle(self: ResourcePackChunkRequestPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "resourcepackchunkrequestpacket_handle".} =
  callback.handle(source, self)
