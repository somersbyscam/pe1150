import api

proc destruct(self: ChunkRadiusUpdatedPacket) {.impl: "chunkradiusupdatedpacket_destruct".} =
  discard

proc getId(self: ChunkRadiusUpdatedPacket): int32 {.impl: "chunkradiusupdatedpacket_getId".} =
  70

proc getName(self: ChunkRadiusUpdatedPacket): string {.impl: "chunkradiusupdatedpacket_getName".} =
  "ChunkRadiusUpdatedPacket"

proc write(self: ChunkRadiusUpdatedPacket, stream: BinaryStream) {.impl: "chunkradiusupdatedpacket_write".} =
  stream.writeVarInt(self.radius)

proc read(self: ChunkRadiusUpdatedPacket, stream: BinaryStream) {.impl: "chunkradiusupdatedpacket_read".} =
  self.radius = stream.getVarInt()

proc handle(self: ChunkRadiusUpdatedPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "chunkradiusupdatedpacket_handle".} =
  callback.handle(source, self)
