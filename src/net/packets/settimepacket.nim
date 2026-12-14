import api

proc destruct(self: SetTimePacket) {.impl: "settimepacket_destruct".} =
  discard

proc getId(self: SetTimePacket): int32 {.impl: "settimepacket_getId".} =
  10

proc getName(self: SetTimePacket): string {.impl: "settimepacket_getName".} =
  "SetTimePacket"

proc write(self: SetTimePacket, stream: BinaryStream) {.impl: "settimepacket_write".} =
  stream.writeVarInt(self.time)

proc read(self: SetTimePacket, stream: BinaryStream) {.impl: "settimepacket_read".} =
  self.time = stream.getVarInt()

proc handle(self: SetTimePacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "settimepacket_handle".} =
  callback.handle(source, self)
