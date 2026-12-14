import api, serialize

proc destruct(self: MobEquipmentPacket) {.impl: "mobequipmentpacket_destruct".} =
  discard

proc getId(self: MobEquipmentPacket): int32 {.impl: "mobequipmentpacket_getId".} =
  31

proc getName(self: MobEquipmentPacket): string {.impl: "mobequipmentpacket_getName".} =
  "MobEquipmentPacket"

proc write(self: MobEquipmentPacket, stream: BinaryStream) {.impl: "mobequipmentpacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  if not self.unk48:
    stream.writeItem(initItemInstance(self.item))
  else:
    stream.writeItem(self.item.getStrippedNetworkItem())
  stream.writeByte(self.slotByte)
  stream.writeByte(self.selectedSlotByte)
  stream.writeByte(self.containerIdByte)

proc read(self: MobEquipmentPacket, stream: BinaryStream) {.impl: "mobequipmentpacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.item = stream.getItem()
  self.slotByte = stream.getByte()
  self.selectedSlotByte = stream.getByte()
  self.containerIdByte = stream.getByte()
  self.slot = int32(cast[int8](self.slotByte))
  self.selectedSlot = int32(cast[int8](self.selectedSlotByte))
  self.containerId = self.containerIdByte

proc handle(self: MobEquipmentPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "mobequipmentpacket_handle".} =
  callback.handle(source, self)
