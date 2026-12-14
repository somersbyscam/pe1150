import api, serialize

proc destruct(self: ChangeDimensionPacket) {.impl: "changedimensionpacket_destruct".} =
  discard

proc getId(self: ChangeDimensionPacket): int32 {.impl: "changedimensionpacket_getId".} =
  61

proc getName(self: ChangeDimensionPacket): string {.impl: "changedimensionpacket_getName".} =
  "ChangeDimensionPacket"

proc write(self: ChangeDimensionPacket, stream: BinaryStream) {.impl: "changedimensionpacket_write".} =
  stream.writeVarInt(self.dimension)
  stream.writeVec3(self.pos)
  stream.writeBool(self.respawn)

proc read(self: ChangeDimensionPacket, stream: BinaryStream) {.impl: "changedimensionpacket_read".} =
  self.dimension = stream.getVarInt()
  self.pos = stream.getVec3()
  self.respawn = stream.getBool()

proc handle(self: ChangeDimensionPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "changedimensionpacket_handle".} =
  callback.handle(source, self)
