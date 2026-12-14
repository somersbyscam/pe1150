import api, serialize

proc destruct(self: GameRulesChangedPacket) {.impl: "gameruleschangedpacket_destruct".} =
  discard

proc getId(self: GameRulesChangedPacket): int32 {.impl: "gameruleschangedpacket_getId".} =
  73

proc getName(self: GameRulesChangedPacket): string {.impl: "gameruleschangedpacket_getName".} =
  "GameRulesChangedPacket"

proc write(self: GameRulesChangedPacket, stream: BinaryStream) {.impl: "gameruleschangedpacket_write".} =
  stream.writeGameRulesData(self.data)

proc read(self: GameRulesChangedPacket, stream: BinaryStream) {.impl: "gameruleschangedpacket_read".} =
  self.data = stream.getGameRulesData()

proc handle(self: GameRulesChangedPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "gameruleschangedpacket_handle".} =
  callback.handle(source, self)
