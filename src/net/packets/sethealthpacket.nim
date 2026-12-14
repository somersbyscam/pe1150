import api

proc destruct(self: SetHealthPacket) {.impl: "sethealthpacket_destruct".} =
  discard

proc getId(self: SetHealthPacket): int32 {.impl: "sethealthpacket_getId".} =
  42

proc getName(self: SetHealthPacket): string {.impl: "sethealthpacket_getName".} =
  "SetHealthPacket"

proc write(self: SetHealthPacket, stream: BinaryStream) {.impl: "sethealthpacket_write".} =
  stream.writeVarInt(self.health)

proc read(self: SetHealthPacket, stream: BinaryStream) {.impl: "sethealthpacket_read".} =
  self.health = stream.getVarInt()

proc handle(self: SetHealthPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "sethealthpacket_handle".} =
  callback.handle(source, self)
