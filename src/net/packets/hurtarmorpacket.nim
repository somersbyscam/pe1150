import api

proc destruct(self: HurtArmorPacket) {.impl: "hurtarmorpacket_destruct".} =
  discard

proc getId(self: HurtArmorPacket): int32 {.impl: "hurtarmorpacket_getId".} =
  38

proc getName(self: HurtArmorPacket): string {.impl: "hurtarmorpacket_getName".} =
  "HurtArmorPacket"

proc write(self: HurtArmorPacket, stream: BinaryStream) {.impl: "hurtarmorpacket_write".} =
  stream.writeVarInt(self.health)

proc read(self: HurtArmorPacket, stream: BinaryStream) {.impl: "hurtarmorpacket_read".} =
  self.health = stream.getVarInt()

proc handle(self: HurtArmorPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "hurtarmorpacket_handle".} =
  callback.handle(source, self)
