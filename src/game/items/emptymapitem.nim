import api

proc construct(self: EmptyMapItem) {.impl: "emptymapitem_construct".} =
  construct(ComplexItem(self), "emptyMap", 0x8b)
  discard Item_setStackedByData(self, true)

proc use(self: EmptyMapItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "emptymapitem_use".} =
  let level = player.getLevel()
  var map = initItemInstance(Item.mFilledMap, 1)
  if cast[int16](uint16(inst.getAuxValue() and 0xffff)) == 2:
    EmptyMapItem.addPlayerMarker(map)
  if not level.isClientSide():
    inst.remove(1)
    let index = player.getMapIndex()
    player.setMapIndex(index + 1)
    MapItem.setMapNameIndex(map, index)
    let data = level.createMapSavedData(EntityUniqueID(id: -1'i64))
    MapItem.setItemInstanceInfo(map, data)
    data.scale = cast[int8](uint8(MapConstants.DEFAULT_SCALE and 0xff))
    data.setOrigin(player.getPos(), int32(data.scale))
    data.unk18 = int32(player.getDimensionId())
    data.dirty = true
    let mapPacket = newClientboundMapItemDataPacket(data, level)
    player.getLevel().getPacketSender().send(mapPacket)
    if uint8(player.getSupplies().getSelectedContainerId()) == 0x7b or inst.count != 0:
      let selected = player.getSupplies().getSelectedSlot()
      let usePacket = UseItemPacket(unk4: 2, unk8: 1, pos: BlockPos(x: 0, y: 0, z: 0), blockId: 0, face: -1,
        playerPos: Vec3(x: 0.0, y: 0.0, z: 0.0), clickPos: Vec3(x: 0.0, y: 0.0, z: 0.0), item: map, slot: selected.slot)
      player.getLevel().getPacketSender().send(player.clientId, usePacket)
      if not player.getSupplies().add(map, true):
        player.drop(map, false)
    else:
      discard inst.assign(map)
      let selected = player.getSupplies().getSelectedSlot()
      let slotPacket = ReplaceItemInSlotPacket(unk4: 2, unk8: 1, item: inst, slot: selected.slot)
      player.getRegion().getLevel2().getPacketSender().send(player.clientId, slotPacket)
  elif inst.count > 1:
    inst.remove(1)
  addr inst

proc addPlayerMarker(T: typedesc[EmptyMapItem], inst: var ItemInstance) {.impl: "emptymapitem_addPlayerMarker".} =
  if not inst.hasUserData():
    inst.setUserData(newCompoundTag())
  inst.getUserData().putBoolean(MapItem.TAG_MAP_PLAYER_DISPLAY, true)

proc requiresInteract(self: EmptyMapItem): bool {.impl: "emptymapitem_requiresInteract".} = true

proc getInteractText(self: EmptyMapItem, player: Player): string {.impl: "emptymapitem_getInteractText".} =
  I18n.get("action.interact.createMap")

proc buildDescriptionName(self: EmptyMapItem, inst: ItemInstance): string {.impl: "emptymapitem_buildDescriptionName".} =
  if cast[int16](uint16(inst.getAuxValue() and 0xffff)) == 2:
    return I18n.get("item.emptyLocatorMap.name")
  I18n.get("item.emptyMap.name")

proc destruct(self: EmptyMapItem) {.impl: "emptymapitem_destruct".} = ComplexItem_destruct(self)
