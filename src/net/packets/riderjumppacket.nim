import api

proc destruct(self: RiderJumpPacket) {.impl: "riderjumppacket_destruct".} =
  discard

proc getId(self: RiderJumpPacket): int32 {.impl: "riderjumppacket_getId".} =
  20

proc getName(self: RiderJumpPacket): string {.impl: "riderjumppacket_getName".} =
  "RiderJumpPacket"

proc write(self: RiderJumpPacket, stream: BinaryStream) {.impl: "riderjumppacket_write".} =
  stream.writeVarInt(self.jumpStrength)

proc read(self: RiderJumpPacket, stream: BinaryStream) {.impl: "riderjumppacket_read".} =
  self.jumpStrength = stream.getVarInt()

proc handle(self: RiderJumpPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "riderjumppacket_handle".} =
  callback.handle(source, self)
