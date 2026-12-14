import api, serialize

proc destruct(self: AddHangingEntityPacket) {.impl: "addhangingentitypacket_destruct".} =
  discard

proc getId(self: AddHangingEntityPacket): int32 {.impl: "addhangingentitypacket_getId".} =
  16

proc getName(self: AddHangingEntityPacket): string {.impl: "addhangingentitypacket_getName".} =
  "AddHangingEntityPacket"

proc write(self: AddHangingEntityPacket, stream: BinaryStream) {.impl: "addhangingentitypacket_write".} =
  stream.writeUniqueId(self.uniqueId)
  stream.writeRuntimeId(self.runtimeId)
  stream.writeNetBlockPos(self.pos)
  stream.writeVarInt(self.direction)

proc read(self: AddHangingEntityPacket, stream: BinaryStream) {.impl: "addhangingentitypacket_read".} =
  self.uniqueId = stream.getUniqueId()
  self.runtimeId = stream.getRuntimeId()
  self.pos = stream.getNetBlockPos()
  self.direction = stream.getVarInt()
