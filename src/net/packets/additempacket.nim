import api, serialize

proc destruct(self: AddItemPacket) {.impl: "additempacket_destruct".} =
  discard

proc getId(self: AddItemPacket): int32 {.impl: "additempacket_getId".} =
  75

proc getName(self: AddItemPacket): string {.impl: "additempacket_getName".} =
  "AddItemPacket"

proc write(self: AddItemPacket, stream: BinaryStream) {.impl: "additempacket_write".} =
  stream.writeItem(self.item)

proc read(self: AddItemPacket, stream: BinaryStream) {.impl: "additempacket_read".} =
  self.item = stream.getItem()

proc handle(self: AddItemPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "additempacket_handle".} =
  callback.handle(source, self)
