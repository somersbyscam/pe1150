import api, serialize

proc destruct(self: ShowCreditsPacket) {.impl: "showcreditspacket_destruct".} =
  discard

proc getId(self: ShowCreditsPacket): int32 {.impl: "showcreditspacket_getId".} =
  77

proc getName(self: ShowCreditsPacket): string {.impl: "showcreditspacket_getName".} =
  "ShowCreditsPacket"

proc write(self: ShowCreditsPacket, stream: BinaryStream) {.impl: "showcreditspacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  stream.writeVarInt(self.state)

proc read(self: ShowCreditsPacket, stream: BinaryStream) {.impl: "showcreditspacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.state = stream.getVarInt()

proc handle(self: ShowCreditsPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "showcreditspacket_handle".} =
  callback.handle(source, self)
