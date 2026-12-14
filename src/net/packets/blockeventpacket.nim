import api, serialize

proc destruct(self: BlockEventPacket) {.impl: "blockeventpacket_destruct".} =
  discard

proc getId(self: BlockEventPacket): int32 {.impl: "blockeventpacket_getId".} =
  27

proc getName(self: BlockEventPacket): string {.impl: "blockeventpacket_getName".} =
  "BlockEventPacket"

proc write(self: BlockEventPacket, stream: BinaryStream) {.impl: "blockeventpacket_write".} =
  stream.writeNetBlockPos(self.pos)
  stream.writeVarInt(self.b0)
  stream.writeVarInt(self.b1)

proc read(self: BlockEventPacket, stream: BinaryStream) {.impl: "blockeventpacket_read".} =
  self.pos = stream.getNetBlockPos()
  self.b0 = stream.getVarInt()
  self.b1 = stream.getVarInt()

proc handle(self: BlockEventPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "blockeventpacket_handle".} =
  callback.handle(source, self)
