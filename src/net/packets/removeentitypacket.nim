import api, serialize

proc destruct(self: RemoveEntityPacket) {.impl: "removeentitypacket_destruct".} =
  discard

proc getId(self: RemoveEntityPacket): int32 {.impl: "removeentitypacket_getId".} =
  14

proc getName(self: RemoveEntityPacket): string {.impl: "removeentitypacket_getName".} =
  "RemoveEntityPacket"

proc write(self: RemoveEntityPacket, stream: BinaryStream) {.impl: "removeentitypacket_write".} =
  stream.writeUniqueId(self.entityId)

proc read(self: RemoveEntityPacket, stream: BinaryStream) {.impl: "removeentitypacket_read".} =
  self.entityId = stream.getUniqueId()

proc handle(self: RemoveEntityPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "removeentitypacket_handle".} =
  callback.handle(source, self)
