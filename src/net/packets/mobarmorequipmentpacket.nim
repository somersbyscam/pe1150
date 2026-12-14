import api, serialize

proc construct(self: MobArmorEquipmentPacket, mob: Mob) {.impl: "mobarmorequipmentpacket_construct".} =
  self.unk4 = 2
  self.unk8 = 1
  self.runtimeId = mob.getRuntimeID()
  self.head = initItemInstance()
  self.torso = initItemInstance()
  self.legs = initItemInstance()
  self.feet = initItemInstance()
  self.unkc4 = false
  MobArmorEquipmentPacket.get(self.head, mob.getArmor(ArmorSlot(0))[])
  MobArmorEquipmentPacket.get(self.torso, mob.getArmor(ArmorSlot(1))[])
  MobArmorEquipmentPacket.get(self.legs, mob.getArmor(ArmorSlot(2))[])
  MobArmorEquipmentPacket.get(self.feet, mob.getArmor(ArmorSlot(3))[])

proc destruct(self: MobArmorEquipmentPacket) {.impl: "mobarmorequipmentpacket_destruct".} =
  discard

proc get(T: typedesc[MobArmorEquipmentPacket], a0: var ItemInstance, a1: ItemInstance) {.impl: "mobarmorequipmentpacket_get".} =
  a0 = a1.clone()

proc getId(self: MobArmorEquipmentPacket): int32 {.impl: "mobarmorequipmentpacket_getId".} =
  32

proc getName(self: MobArmorEquipmentPacket): string {.impl: "mobarmorequipmentpacket_getName".} =
  "MobArmorEquipmentPacket"

proc write(self: MobArmorEquipmentPacket, stream: BinaryStream) {.impl: "mobarmorequipmentpacket_write".} =
  stream.writeRuntimeId(self.runtimeId)
  if not self.unkc4:
    stream.writeItem(initItemInstance(self.head))
  else:
    stream.writeItem(self.head.getStrippedNetworkItem())
  if not self.unkc4:
    stream.writeItem(initItemInstance(self.torso))
  else:
    stream.writeItem(self.torso.getStrippedNetworkItem())
  if not self.unkc4:
    stream.writeItem(initItemInstance(self.legs))
  else:
    stream.writeItem(self.legs.getStrippedNetworkItem())
  if not self.unkc4:
    stream.writeItem(initItemInstance(self.feet))
  else:
    stream.writeItem(self.feet.getStrippedNetworkItem())

proc read(self: MobArmorEquipmentPacket, stream: BinaryStream) {.impl: "mobarmorequipmentpacket_read".} =
  self.runtimeId = stream.getRuntimeId()
  self.head = stream.getItem()
  self.torso = stream.getItem()
  self.legs = stream.getItem()
  self.feet = stream.getItem()

proc handle(self: MobArmorEquipmentPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "mobarmorequipmentpacket_handle".} =
  callback.handle(source, self)

proc construct(self: MobArmorEquipmentPacket) {.impl: "mobarmorequipmentpacket_constructV2".} =
  self.unk4 = 2
  self.unk8 = 1
  self.runtimeId = EntityRuntimeID(id: 0)
  self.head = initItemInstance()
  self.torso = initItemInstance()
  self.legs = initItemInstance()
  self.feet = initItemInstance()
  self.unkc4 = false

proc construct(self: MobArmorEquipmentPacket, other: MobArmorEquipmentPacket) {.impl: "mobarmorequipmentpacket_constructV3".} =
  self.unk4 = other.unk4
  self.unk8 = other.unk8
  self.runtimeId = other.runtimeId
  self.head = initItemInstance(other.head)
  self.torso = initItemInstance(other.torso)
  self.legs = initItemInstance(other.legs)
  self.feet = initItemInstance(other.feet)
  self.unkc4 = other.unkc4
