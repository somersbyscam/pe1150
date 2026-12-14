import api, serialize

proc destruct(self: ReplaceItemInSlotPacket) {.impl: "replaceiteminslotpacket_destruct".} =
  discard

proc getId(self: ReplaceItemInSlotPacket): int32 {.impl: "replaceiteminslotpacket_getId".} =
  72

proc getName(self: ReplaceItemInSlotPacket): string {.impl: "replaceiteminslotpacket_getName".} =
  "ReplaceSelectedItemPacket"

proc write(self: ReplaceItemInSlotPacket, stream: BinaryStream) {.impl: "replaceiteminslotpacket_write".} =
  stream.writeItem(self.item)
  stream.writeSignedInt(self.slot)

proc read(self: ReplaceItemInSlotPacket, stream: BinaryStream) {.impl: "replaceiteminslotpacket_read".} =
  self.item = stream.getItem()
  self.slot = stream.getSignedInt()

proc handle(self: ReplaceItemInSlotPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "replaceiteminslotpacket_handle".} =
  callback.handle(source, self)
