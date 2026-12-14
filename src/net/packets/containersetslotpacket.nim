import api, serialize

proc destruct(self: ContainerSetSlotPacket) {.impl: "containersetslotpacket_destruct".} =
  discard

proc getId(self: ContainerSetSlotPacket): int32 {.impl: "containersetslotpacket_getId".} =
  50

proc getName(self: ContainerSetSlotPacket): string {.impl: "containersetslotpacket_getName".} =
  "ContainerSetSlotPacket"

proc write(self: ContainerSetSlotPacket, stream: BinaryStream) {.impl: "containersetslotpacket_write".} =
  stream.writeByte(self.containerId)
  stream.writeVarInt(self.slot)
  stream.writeVarInt(self.hotbarSlot)
  stream.writeItem(self.item)
  stream.writeByte(self.selectSlot)

proc read(self: ContainerSetSlotPacket, stream: BinaryStream) {.impl: "containersetslotpacket_read".} =
  self.containerId = stream.getByte()
  self.slot = stream.getVarInt()
  self.hotbarSlot = stream.getVarInt()
  self.item = stream.getItem()
  self.selectSlot = stream.getByte()

proc handle(self: ContainerSetSlotPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "containersetslotpacket_handle".} =
  callback.handle(source, self)
