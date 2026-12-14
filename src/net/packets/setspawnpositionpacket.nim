import api, serialize

proc destruct(self: SetSpawnPositionPacket) {.impl: "setspawnpositionpacket_destruct".} =
  discard

proc getId(self: SetSpawnPositionPacket): int32 {.impl: "setspawnpositionpacket_getId".} =
  43

proc getName(self: SetSpawnPositionPacket): string {.impl: "setspawnpositionpacket_getName".} =
  "SetSpawnPositionPacket"

proc write(self: SetSpawnPositionPacket, stream: BinaryStream) {.impl: "setspawnpositionpacket_write".} =
  stream.writeVarInt(self.spawnType)
  stream.writeNetBlockPos(self.pos)
  stream.writeBool(self.forced)

proc read(self: SetSpawnPositionPacket, stream: BinaryStream) {.impl: "setspawnpositionpacket_read".} =
  self.spawnType = stream.getVarInt()
  self.pos = stream.getNetBlockPos()
  self.forced = stream.getBool()

proc handle(self: SetSpawnPositionPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "setspawnpositionpacket_handle".} =
  callback.handle(source, self)
