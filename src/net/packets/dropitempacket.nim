import api, serialize

proc destruct(self: DropItemPacket) {.impl: "dropitempacket_destruct".} =
  discard

proc getId(self: DropItemPacket): int32 {.impl: "dropitempacket_getId".} =
  46

proc getName(self: DropItemPacket): string {.impl: "dropitempacket_getName".} =
  "DropItemPacket"

proc write(self: DropItemPacket, stream: BinaryStream) {.impl: "dropitempacket_write".} =
  stream.writeByte(self.dropType)
  stream.writeItem(self.item)

proc read(self: DropItemPacket, stream: BinaryStream) {.impl: "dropitempacket_read".} =
  self.dropType = stream.getByte()
  self.item = stream.getItem()

proc handle(self: DropItemPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "dropitempacket_handle".} =
  callback.handle(source, self)
