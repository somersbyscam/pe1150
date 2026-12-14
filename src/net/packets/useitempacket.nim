import api, serialize

proc destruct(self: UseItemPacket) {.impl: "useitempacket_destruct".} =
  discard

proc getId(self: UseItemPacket): int32 {.impl: "useitempacket_getId".} =
  35

proc getName(self: UseItemPacket): string {.impl: "useitempacket_getName".} =
  "UseItemPacket"

proc write(self: UseItemPacket, stream: BinaryStream) {.impl: "useitempacket_write".} =
  stream.writeNetBlockPos(self.pos)
  stream.writeUnsignedVarInt(uint32(self.blockId))
  stream.writeVarInt(int32(self.face))
  stream.writeVec3(self.clickPos)
  stream.writeVec3(self.playerPos)
  stream.writeVarInt(self.slot)
  stream.writeItem(self.item)

proc read(self: UseItemPacket, stream: BinaryStream) {.impl: "useitempacket_read".} =
  self.pos = stream.getNetBlockPos()
  self.blockId = uint8(stream.getUnsignedVarInt() and 0xff)
  self.face = cast[int8](stream.getVarInt() and 0xff)
  self.clickPos = stream.getVec3()
  self.playerPos = stream.getVec3()
  self.slot = stream.getVarInt()
  self.item = stream.getItem()

proc handle(self: UseItemPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "useitempacket_handle".} =
  callback.handle(source, self)
