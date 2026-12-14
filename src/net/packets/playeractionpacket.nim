import api, serialize

proc destruct(self: PlayerActionPacket) {.impl: "playeractionpacket_destruct".} =
  discard

proc getId(self: PlayerActionPacket): int32 {.impl: "playeractionpacket_getId".} =
  36

proc getName(self: PlayerActionPacket): string {.impl: "playeractionpacket_getName".} =
  "PlayerActionPacket"

proc write(self: PlayerActionPacket, stream: BinaryStream) {.impl: "playeractionpacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeVarInt(self.action)
  stream.writeNetBlockPos(self.pos)
  stream.writeVarInt(self.face)

proc read(self: PlayerActionPacket, stream: BinaryStream) {.impl: "playeractionpacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.action = stream.getVarInt()
  self.pos = stream.getNetBlockPos()
  self.face = stream.getVarInt()

proc handle(self: PlayerActionPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "playeractionpacket_handle".} =
  callback.handle(source, self)
