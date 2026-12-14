import api, serialize

proc destruct(self: TakeItemEntityPacket) {.impl: "takeitementitypacket_destruct".} =
  discard

proc getId(self: TakeItemEntityPacket): int32 {.impl: "takeitementitypacket_getId".} =
  17

proc getName(self: TakeItemEntityPacket): string {.impl: "takeitementitypacket_getName".} =
  "TakeItemEntityPacket"

proc write(self: TakeItemEntityPacket, stream: BinaryStream) {.impl: "takeitementitypacket_write".} =
  stream.writeRuntimeId(self.itemId)
  stream.writeRuntimeId(self.playerId)

proc read(self: TakeItemEntityPacket, stream: BinaryStream) {.impl: "takeitementitypacket_read".} =
  self.itemId = stream.getRuntimeId()
  self.playerId = stream.getRuntimeId()

proc handle(self: TakeItemEntityPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "takeitementitypacket_handle".} =
  callback.handle(source, self)
