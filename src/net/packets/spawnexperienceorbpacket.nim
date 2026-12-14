import api, serialize

proc destruct(self: SpawnExperienceOrbPacket) {.impl: "spawnexperienceorbpacket_destruct".} =
  discard

proc getId(self: SpawnExperienceOrbPacket): int32 {.impl: "spawnexperienceorbpacket_getId".} =
  66

proc getName(self: SpawnExperienceOrbPacket): string {.impl: "spawnexperienceorbpacket_getName".} =
  "SpawnExperienceOrbPacket"

proc write(self: SpawnExperienceOrbPacket, stream: BinaryStream) {.impl: "spawnexperienceorbpacket_write".} =
  stream.writeVec3(self.pos)
  stream.writeVarInt(self.count)

proc read(self: SpawnExperienceOrbPacket, stream: BinaryStream) {.impl: "spawnexperienceorbpacket_read".} =
  self.pos = stream.getVec3()
  self.count = stream.getVarInt()

proc handle(self: SpawnExperienceOrbPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "spawnexperienceorbpacket_handle".} =
  callback.handle(source, self)
