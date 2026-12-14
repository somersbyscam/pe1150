import api

proc construct(self: EquippableComponent, entity: Entity) {.impl: "equippablecomponent_construct".} =
  self.entity = entity
  self.slots = @[]
  if entity.description != nil and entity.description.equippable != nil:
    self.slots = entity.description.equippable.slots

proc initFromDefinition(T: typedesc[EquippableComponent]) {.impl: "equippablecomponent_initFromDefinition".} = discard

proc onItemChanged(self: EquippableComponent, slot: uint32, item: Item) {.impl: "equippablecomponent_onItemChanged".} =
  let desc = self.entity.description
  let equippable = desc.equippable
  if equippable == nil or slot >= uint32(equippable.slots.len):
    return
  if equippable.slots[int(slot)].item == nil:
    return
  var params: VariantParameterList
  self.entity.initParams(params)
  if equippable.slots[int(slot)].item == item:
    discard desc[].executeTrigger(self.entity, equippable.slots[int(slot)].onEquip, params)
  else:
    discard desc[].executeTrigger(self.entity, equippable.slots[int(slot)].onUnequip, params)

proc getSlot(self: EquippableComponent, slot: int32): seq[ItemInstance] {.impl: "equippablecomponent_getSlot".} =
  for s in self.slots:
    if s.slot == slot:
      return copyItems(s.acceptedItems)

proc getSlotCount(self: EquippableComponent): int32 {.impl: "equippablecomponent_getSlotCount".} = int32(self.slots.len)

proc createDataPacket(self: EquippableComponent, id: ContainerID): UpdateEquipPacket {.impl: "equippablecomponent_createDataPacket".} =
  let tag = self.createTag()
  let uid = self.entity.getUniqueID()
  UpdateEquipPacket(unk4: 2, unk8: 1, containerId: uint8(int32(id) and 0xff), containerType: 0xc,
    unk10: 0, entityId: uid, data: tag)

proc createTag(self: EquippableComponent): CompoundTag {.impl: "equippablecomponent_createTag".} =
  result = newCompoundTag()
  let desc = self.entity.description
  if desc.equippable == nil:
    return
  let list = newListTag()
  for slot in desc.equippable.slots:
    let tag = newCompoundTag()
    tag.putInt("slotNumber", slot.slot)
    let item = initItemInstance(slot.item)
    tag.put("item", item.save())
    let accepted = newListTag()
    for it in slot.acceptedItems:
      let entry = newCompoundTag()
      entry.put("slotItem", it.save())
      accepted.add(entry)
    tag.put("acceptedItems", accepted)
    list.add(tag)
  result.put("slots", list)

proc setDataFromPacket(self: EquippableComponent, packet: UpdateEquipPacket) {.impl: "equippablecomponent_setDataFromPacket".} =
  self.slots.setLen(0)
  let list = packet.data.getList("slots")
  if list == nil:
    return
  var i = 0'i32
  while i < list.size():
    let entry = list.getCompound(uint32(i))
    var slot = initSlotDescriptor()
    slot.item = ItemInstance.fromTag(entry.getCompound("item")).item
    slot.slot = entry.getInt("slotNumber")
    let accepted = entry.getList("acceptedItems")
    if accepted != nil:
      var j = 0'i32
      while j < accepted.size():
        slot.acceptedItems.add ItemInstance.fromTag(accepted.getCompound(uint32(j)).getCompound("slotItem"))
        j = j + 1
    self.slots.add slot
    i = i + 1
