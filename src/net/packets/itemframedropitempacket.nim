import api, serialize

proc destruct(self: ItemFrameDropItemPacket) {.impl: "itemframedropitempacket_destruct".} =
  discard

proc getId(self: ItemFrameDropItemPacket): int32 {.impl: "itemframedropitempacket_getId".} =
  71

proc getName(self: ItemFrameDropItemPacket): string {.impl: "itemframedropitempacket_getName".} =
  "ItemFrameDropItemPacket"

proc write(self: ItemFrameDropItemPacket, stream: BinaryStream) {.impl: "itemframedropitempacket_write".} =
  stream.writeNetBlockPos(self.pos)

proc read(self: ItemFrameDropItemPacket, stream: BinaryStream) {.impl: "itemframedropitempacket_read".} =
  self.pos = stream.getNetBlockPos()

proc handle(self: ItemFrameDropItemPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "itemframedropitempacket_handle".} =
  callback.handle(source, self)
