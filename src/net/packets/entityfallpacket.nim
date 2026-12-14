import api, serialize

proc destruct(self: EntityFallPacket) {.impl: "entityfallpacket_destruct".} =
  discard

proc getId(self: EntityFallPacket): int32 {.impl: "entityfallpacket_getId".} =
  37

proc getName(self: EntityFallPacket): string {.impl: "entityfallpacket_getName".} =
  "PlayerFallPacket"

proc write(self: EntityFallPacket, stream: BinaryStream) {.impl: "entityfallpacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeFloat(self.fallDistance)
  stream.writeBool(self.inVoid)

proc read(self: EntityFallPacket, stream: BinaryStream) {.impl: "entityfallpacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.fallDistance = stream.getFloat()
  self.inVoid = stream.getBool()

proc handle(self: EntityFallPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "entityfallpacket_handle".} =
  callback.handle(source, self)
