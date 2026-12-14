import api, serialize

proc destruct(self: UpdateEquipPacket) {.impl: "updateequippacket_destruct".} =
  discard

proc getId(self: UpdateEquipPacket): int32 {.impl: "updateequippacket_getId".} =
  82

proc getName(self: UpdateEquipPacket): string {.impl: "updateequippacket_getName".} =
  ""

proc write(self: UpdateEquipPacket, stream: BinaryStream) {.impl: "updateequippacket_write".} =
  stream.writeByte(self.containerId)
  stream.writeByte(self.containerType)
  stream.writeVarInt(self.unk10)
  stream.writeUniqueId(self.entityId)
  let output = BinaryDataOutput(stream: stream)
  Tag.writeNamedTag(self.data.getName(), self.data, output)

proc read(self: UpdateEquipPacket, stream: BinaryStream) {.impl: "updateequippacket_read".} =
  self.containerId = stream.getByte()
  self.containerType = stream.getByte()
  self.unk10 = stream.getVarInt()
  self.entityId = stream.getUniqueId()
  let input = BinaryDataInput(stream: stream)
  let tag = NbtIo.read(input)
  discard self.data.assign(tag)

proc handle(self: UpdateEquipPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "updateequippacket_handle".} =
  callback.handle(source, self)
