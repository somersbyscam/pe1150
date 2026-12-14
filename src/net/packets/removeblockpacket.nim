import api, serialize

proc destruct(self: RemoveBlockPacket) {.impl: "removeblockpacket_destruct".} =
  discard

proc getId(self: RemoveBlockPacket): int32 {.impl: "removeblockpacket_getId".} =
  21

proc getName(self: RemoveBlockPacket): string {.impl: "removeblockpacket_getName".} =
  "RemoveBlockPacket"

proc write(self: RemoveBlockPacket, stream: BinaryStream) {.impl: "removeblockpacket_write".} =
  stream.writeNetBlockPos(self.pos)

proc read(self: RemoveBlockPacket, stream: BinaryStream) {.impl: "removeblockpacket_read".} =
  self.pos = stream.getNetBlockPos()

proc handle(self: RemoveBlockPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "removeblockpacket_handle".} =
  callback.handle(source, self)
