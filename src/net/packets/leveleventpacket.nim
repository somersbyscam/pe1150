import api, serialize

proc destruct(self: LevelEventPacket) {.impl: "leveleventpacket_destruct".} =
  discard

proc getId(self: LevelEventPacket): int32 {.impl: "leveleventpacket_getId".} =
  26

proc getName(self: LevelEventPacket): string {.impl: "leveleventpacket_getName".} =
  "LevelEventPacket"

proc write(self: LevelEventPacket, stream: BinaryStream) {.impl: "leveleventpacket_write".} =
  stream.writeVarInt(self.eventId)
  stream.writeVec3(self.pos)
  stream.writeVarInt(self.data)

proc read(self: LevelEventPacket, stream: BinaryStream) {.impl: "leveleventpacket_read".} =
  self.eventId = stream.getVarInt()
  self.pos = stream.getVec3()
  self.data = stream.getVarInt()

proc handle(self: LevelEventPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "leveleventpacket_handle".} =
  callback.handle(source, self)
