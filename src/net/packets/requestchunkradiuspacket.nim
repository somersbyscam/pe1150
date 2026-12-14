import api

proc destruct(self: RequestChunkRadiusPacket) {.impl: "requestchunkradiuspacket_destruct".} =
  discard

proc getId(self: RequestChunkRadiusPacket): int32 {.impl: "requestchunkradiuspacket_getId".} =
  69

proc getName(self: RequestChunkRadiusPacket): string {.impl: "requestchunkradiuspacket_getName".} =
  "RequestChunkRadiusPacket"

proc write(self: RequestChunkRadiusPacket, stream: BinaryStream) {.impl: "requestchunkradiuspacket_write".} =
  stream.writeVarInt(self.radius)

proc read(self: RequestChunkRadiusPacket, stream: BinaryStream) {.impl: "requestchunkradiuspacket_read".} =
  self.radius = stream.getVarInt()

proc handle(self: RequestChunkRadiusPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "requestchunkradiuspacket_handle".} =
  callback.handle(source, self)
