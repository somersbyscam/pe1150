import api

proc destruct(self: SetPlayerGameTypePacket) {.impl: "setplayergametypepacket_destruct".} =
  discard

proc getId(self: SetPlayerGameTypePacket): int32 {.impl: "setplayergametypepacket_getId".} =
  62

proc getName(self: SetPlayerGameTypePacket): string {.impl: "setplayergametypepacket_getName".} =
  "SetPlayerGameTypePacket"

proc write(self: SetPlayerGameTypePacket, stream: BinaryStream) {.impl: "setplayergametypepacket_write".} =
  stream.writeVarInt(self.gameType)

proc read(self: SetPlayerGameTypePacket, stream: BinaryStream) {.impl: "setplayergametypepacket_read".} =
  self.gameType = stream.getVarInt()

proc handle(self: SetPlayerGameTypePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "setplayergametypepacket_handle".} =
  callback.handle(source, self)
