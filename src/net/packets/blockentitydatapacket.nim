import api, serialize

proc destruct(self: BlockEntityDataPacket) {.impl: "blockentitydatapacket_destruct".} =
  discard

proc getId(self: BlockEntityDataPacket): int32 {.impl: "blockentitydatapacket_getId".} =
  56

proc getName(self: BlockEntityDataPacket): string {.impl: "blockentitydatapacket_getName".} =
  "BlockEntityDataPacket"

proc write(self: BlockEntityDataPacket, stream: BinaryStream) {.impl: "blockentitydatapacket_write".} =
  stream.writeNetBlockPos(self.pos)
  let output = BinaryDataOutput(stream: stream)
  Tag.writeNamedTag(self.data.getName(), self.data, output)

proc read(self: BlockEntityDataPacket, stream: BinaryStream) {.impl: "blockentitydatapacket_read".} =
  self.pos = stream.getNetBlockPos()
  let input = BinaryDataInput(stream: stream)
  self.data = NbtIo.read(input)

proc handle(self: BlockEntityDataPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "blockentitydatapacket_handle".} =
  callback.handle(source, self)
