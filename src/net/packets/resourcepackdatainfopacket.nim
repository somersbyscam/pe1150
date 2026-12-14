import api

proc destruct(self: ResourcePackDataInfoPacket) {.impl: "resourcepackdatainfopacket_destruct".} =
  discard

proc getId(self: ResourcePackDataInfoPacket): int32 {.impl: "resourcepackdatainfopacket_getId".} =
  83

proc getName(self: ResourcePackDataInfoPacket): string {.impl: "resourcepackdatainfopacket_getName".} =
  "ResourcePackDataInfoPacket"

proc write(self: ResourcePackDataInfoPacket, stream: BinaryStream) {.impl: "resourcepackdatainfopacket_write".} =
  stream.writeString(self.packId)
  stream.writeUnsignedInt(self.maxChunkSize)
  stream.writeUnsignedInt(self.chunkCount)
  stream.writeUnsignedInt64(self.compressedPackSize)
  stream.writeString(self.hash)

proc read(self: ResourcePackDataInfoPacket, stream: BinaryStream) {.impl: "resourcepackdatainfopacket_read".} =
  self.packId = stream.getString()
  self.maxChunkSize = stream.getUnsignedInt()
  self.chunkCount = stream.getUnsignedInt()
  self.compressedPackSize = stream.getUnsignedInt64()
  self.hash = stream.getString()

proc handle(self: ResourcePackDataInfoPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "resourcepackdatainfopacket_handle".} =
  callback.handle(source, self)
