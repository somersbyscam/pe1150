import api, serialize

proc destruct(self: BlockPickRequestPacket) {.impl: "blockpickrequestpacket_destruct".} =
  discard

proc getId(self: BlockPickRequestPacket): int32 {.impl: "blockpickrequestpacket_getId".} =
  34

proc getName(self: BlockPickRequestPacket): string {.impl: "blockpickrequestpacket_getName".} =
  "BlockPickRequestPacket"

proc write(self: BlockPickRequestPacket, stream: BinaryStream) {.impl: "blockpickrequestpacket_write".} =
  stream.writeBlockPos(self.pos)
  stream.writeByte(self.slot)

proc read(self: BlockPickRequestPacket, stream: BinaryStream) {.impl: "blockpickrequestpacket_read".} =
  self.pos = stream.getBlockPos()
  self.slot = stream.getByte()

proc handle(self: BlockPickRequestPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "blockpickrequestpacket_handle".} =
  callback.handle(source, self)
