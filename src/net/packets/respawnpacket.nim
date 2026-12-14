import api, serialize

proc destruct(self: RespawnPacket) {.impl: "respawnpacket_destruct".} =
  discard

proc getId(self: RespawnPacket): int32 {.impl: "respawnpacket_getId".} =
  45

proc getName(self: RespawnPacket): string {.impl: "respawnpacket_getName".} =
  "RespawnPacket"

proc write(self: RespawnPacket, stream: BinaryStream) {.impl: "respawnpacket_write".} =
  stream.writeVec3(self.pos)

proc read(self: RespawnPacket, stream: BinaryStream) {.impl: "respawnpacket_read".} =
  self.pos = stream.getVec3()

proc handle(self: RespawnPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "respawnpacket_handle".} =
  callback.handle(source, self)
