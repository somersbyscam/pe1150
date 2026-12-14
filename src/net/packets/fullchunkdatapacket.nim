import api, serialize

proc destruct(self: FullChunkDataPacket) {.impl: "fullchunkdatapacket_destruct".} =
  discard

proc getId(self: FullChunkDataPacket): int32 {.impl: "fullchunkdatapacket_getId".} =
  58

proc getName(self: FullChunkDataPacket): string {.impl: "fullchunkdatapacket_getName".} =
  "FullChunkDataPacket"

proc write(self: FullChunkDataPacket, stream: BinaryStream) {.impl: "fullchunkdatapacket_write".} =
  stream.writeChunkPos(self.pos)
  stream.writeString(self.data)

proc read(self: FullChunkDataPacket, stream: BinaryStream) {.impl: "fullchunkdatapacket_read".} =
  self.pos = stream.getChunkPos()
  self.data = stream.getString()

proc handle(self: FullChunkDataPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "fullchunkdatapacket_handle".} =
  callback.handle(source, self)
