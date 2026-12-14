import api, serialize

proc destruct(self: UpdateBlockPacket) {.impl: "updateblockpacket_destruct".} =
  discard

proc getId(self: UpdateBlockPacket): int32 {.impl: "updateblockpacket_getId".} =
  22

proc getName(self: UpdateBlockPacket): string {.impl: "updateblockpacket_getName".} =
  "UpdateBlockPacket"

proc write(self: UpdateBlockPacket, stream: BinaryStream) {.impl: "updateblockpacket_write".} =
  stream.writeNetBlockPos(self.pos)
  stream.writeUnsignedVarInt(uint32(self.blockId))
  stream.writeUnsignedVarInt(uint32(self.data) or (uint32(self.flags) shl 4))

proc read(self: UpdateBlockPacket, stream: BinaryStream) {.impl: "updateblockpacket_read".} =
  self.pos = stream.getNetBlockPos()
  self.blockId = uint8(stream.getUnsignedVarInt() and 0xff)
  let packed = stream.getUnsignedVarInt()
  self.data = uint8(packed and 0xf)
  self.flags = uint8((packed shr 4) and 0xff)

proc handle(self: UpdateBlockPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "updateblockpacket_handle".} =
  callback.handle(source, self)
