import api

proc destruct(self: PlayStatusPacket) {.impl: "playstatuspacket_destruct".} =
  discard

proc getId(self: PlayStatusPacket): int32 {.impl: "playstatuspacket_getId".} =
  2

proc getName(self: PlayStatusPacket): string {.impl: "playstatuspacket_getName".} =
  "PlayStatusPacket"

proc write(self: PlayStatusPacket, stream: BinaryStream) {.impl: "playstatuspacket_write".} =
  stream.writeSignedBigEndianInt(self.status)

proc read(self: PlayStatusPacket, stream: BinaryStream) {.impl: "playstatuspacket_read".} =
  self.status = stream.getSignedBigEndianInt()

proc handle(self: PlayStatusPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "playstatuspacket_handle".} =
  callback.handle(source, self)
