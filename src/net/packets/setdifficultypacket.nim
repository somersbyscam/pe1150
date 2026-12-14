import api

proc destruct(self: SetDifficultyPacket) {.impl: "setdifficultypacket_destruct".} =
  discard

proc getId(self: SetDifficultyPacket): int32 {.impl: "setdifficultypacket_getId".} =
  60

proc getName(self: SetDifficultyPacket): string {.impl: "setdifficultypacket_getName".} =
  "SetDifficultyPacket"

proc write(self: SetDifficultyPacket, stream: BinaryStream) {.impl: "setdifficultypacket_write".} =
  stream.writeUnsignedVarInt(self.difficulty)

proc read(self: SetDifficultyPacket, stream: BinaryStream) {.impl: "setdifficultypacket_read".} =
  self.difficulty = stream.getUnsignedVarInt()

proc handle(self: SetDifficultyPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "setdifficultypacket_handle".} =
  callback.handle(source, self)
