import api, serialize

proc destruct(self: EntityEventPacket) {.impl: "entityeventpacket_destruct".} =
  discard

proc getId(self: EntityEventPacket): int32 {.impl: "entityeventpacket_getId".} =
  28

proc getName(self: EntityEventPacket): string {.impl: "entityeventpacket_getName".} =
  "EntityEventPacket"

proc write(self: EntityEventPacket, stream: BinaryStream) {.impl: "entityeventpacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeByte(self.eventId)
  stream.writeVarInt(self.data)

proc read(self: EntityEventPacket, stream: BinaryStream) {.impl: "entityeventpacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.eventId = stream.getByte()
  self.data = stream.getVarInt()

proc handle(self: EntityEventPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "entityeventpacket_handle".} =
  callback.handle(source, self)
