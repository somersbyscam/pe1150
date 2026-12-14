import api
import game/blockentity/blockentitycontainer
import game/entity/entitydatautil

proc sameItemType(slotItem: ItemInstance, id: int32, aux: uint16): bool =
  if not slotItem.isStackedByData():
    return slotItem.getId() == id
  let damageable = slotItem.isDamageableItem()
  var slotValue = slotItem.getId()
  var wanted = id
  if not damageable and slotValue == wanted:
    slotValue = int32(uint16(slotItem.getAuxValue() and 0xffff))
    wanted = int32(aux)
  slotValue == wanted

proc construct(self: ContainerComponent, entity: Entity) {.impl: "containercomponent_construct".} =
  let self {.cursor.} = self
  self.container = nil
  self.entity = entity
  self.canBeSiphonedFrom = false
  self.private = false
  self.restrictToOwner = false
  self.listener.containerContentChanged = proc(slot: int32) {.closure, raises: [].} = self.containerContentChanged(slot)

proc initFromDefinition(self: ContainerComponent) {.impl: "containercomponent_initFromDefinition".} =
  let entity = self.entity
  let desc = entity.description.inventory
  let kind = desc.containerType
  entity.entityData.setByte(0x2d, int8(kind))
  entity.entityData.setInt(0x2e, desc.inventorySize)
  entity.entityData.setInt(0x2f, desc.additionalSlotsPerStrength)
  self.private = desc.private
  self.restrictToOwner = desc.restrictToOwner

  self.rebuildContainer(kind, desc.inventorySize, desc.linkedSlotsSize, desc.canBeSiphonedFrom, 0)

proc rebuildContainer(self: ContainerComponent, kind: ContainerType, size: int32, linkedSlots: int32, canBeSiphonedFrom: bool, slotsPerStrength: int32) {.impl: "containercomponent_rebuildContainer".} =
  var player: Player = nil
  if self.entity.hasCategory(EntityCategory(1)):
    player = cast[Player](self.entity)
  if self.container == nil:
    let fresh = newFillingContainer(player, size, linkedSlots, kind)
    self.container = fresh
    self.container.addContentChangeListener(addr self.listener)
  if self.container.getContainerSize() == size and self.container.getContainerType() == kind:
    self.canBeSiphonedFrom = canBeSiphonedFrom
    return
  let old = self.container
  self.container = nil
  self.container = newFillingContainer(player, size, linkedSlots, kind)
  let oldSize = old.getContainerSize()
  if oldSize > 0 and size > 0:
    var i = 0'i32
    while true:
      let slotItem = old.getItem(i)
      if slotItem.valid and slotItem.item != nil:
        if not slotItem.isNull():
          self.container.setItem(i, slotItem)
          old.setItem(i, ItemInstance.EMPTY_ITEM)
      inc i
      if not (i < oldSize and i < size):
        break
  self.container.addContentChangeListener(addr self.listener)
  old.destruct()
  self.canBeSiphonedFrom = canBeSiphonedFrom

proc addAdditionalSaveData(self: ContainerComponent, tag: CompoundTag) {.impl: "containercomponent_addAdditionalSaveData".} =
  let items = self.container.save()
  tag.put("ChestItems", items)

proc readAdditionalSaveData(self: ContainerComponent, tag: CompoundTag) {.impl: "containercomponent_readAdditionalSaveData".} =
  if tag.contains("ChestItems"):
    self.container.load(tag.getList("ChestItems"))

proc containerContentChanged(self: ContainerComponent, slot: int32) {.impl: "containercomponent_containerContentChanged".} =
  if self.entity.hasType(EntityType(0x100)):
    cast[Mob](self.entity).containerChanged(slot)

proc openContainer(self: ContainerComponent, player: Player): bool {.impl: "containercomponent_openContainer".} =
  if self.entity.getLevel().isClientSide():
    return false
  if self.restrictToOwner:
    let owner = self.entity.getPlayerOwner()
    if owner == nil:
      return false
    let ownerId = Entity(owner).getUniqueID()
    let playerId = Entity(player).getUniqueID()
    if playerId.id != ownerId.id:
      return false
  let kind = self.container.getContainerType()
  let uid = self.entity.getUniqueID()
  case kind
  of ctHopper, ctMinecartHopper:
    player.openHopper(uid)
  of ctCauldron, ctBeacon, ctStructureEditor, ctTrade:
    discard
  of ctHorse:
    player.openHorseInventory(uid)
  of ctMinecartCommandBlock:
    if not player.canUseCommandBlocks():
      return true
    player.openCommandBlockMinecart(uid)
  of ctInventory, ctContainer, ctMinecartChest:
    player.openContainer(uid)
  else:
    return true
  true

proc canBeSiphonedFrom(self: ContainerComponent): bool {.impl: "containercomponent_canBeSiphonedFrom".} = self.canBeSiphonedFrom

proc isPrivate(self: ContainerComponent): bool {.impl: "containercomponent_isPrivate".} = self.private

proc tryMoveInItem(self: ContainerComponent, region: BlockSource, item: var ItemInstance, slot: int32, face: int32, count: int32): bool {.impl: "containercomponent_tryMoveInItem".} =
  let cont = self.container

  if not cont.canPullOutItem(region, slot, face, item):
    return false
  var slotItem: ItemInstance
  construct(slotItem, cont.getItem(slot))
  if not slotItem.valid or slotItem.item == nil or slotItem.isNull():
    var moved: ItemInstance
    construct(moved, item)
    let maxStack = moved.getMaxStackSize()
    moved.count = if uint8(count and 0xff) <= maxStack: uint8(count and 0xff) else: maxStack
    cont.setItem(slot, moved)
    item.remove(count)
  else:
    if not slotItem.isStackable(item) or slotItem.count == slotItem.getMaxStackSize():
      return false
    let have = int32(slotItem.count)
    if int32(slotItem.getMaxStackSize()) < have + count:
      let room = uint8((int32(slotItem.getMaxStackSize()) - int32(slotItem.count)) and 0xff)
      let maxA = slotItem.getMaxStackSize()
      let maxB = slotItem.getMaxStackSize()
      slotItem.count = if maxA <= maxB: maxA else: maxB
      item.remove(int32(room))
    else:
      let sum = uint8((int32(slotItem.count) + count) and 0xff)
      let maxStack = slotItem.getMaxStackSize()
      slotItem.count = if sum <= maxStack: sum else: maxStack
      item.remove(count)
    cont.setItem(slot, slotItem)
  case cont.getContainerType()
  of ctContainer, ctBrewingStand, ctDispenser, ctDropper:
    let owner = containerOwner(cont)
    if owner != nil:
      owner.setChanged()
  of ctHopper:
    let owner = containerOwner(cont)
    if owner != nil:
      if not HopperBlockEntity(owner).hopper.isOnCooldown():
        HopperBlockEntity(owner).hopper.setCooldown(4)
      owner.setChanged()
  else:
    discard
  cont.setContainerChanged(slot)
  true

proc addItem(self: ContainerComponent, item: ItemEntity): bool {.impl: "containercomponent_addItem".} =
  if item.item.isNull() or item.item.count == 0:
    return false
  let region = item.getRegion()
  let count = int32(item.item.count)
  let size = self.container.getContainerSize()
  if size != 0:
    var i = 0'i32
    while true:
      if self.tryMoveInItem(region, item.item, i, -1, count):
        if item.item.count == 0:
          item.remove()
        return true
      inc i
      if i == size:
        break
  false

proc addItem(self: ContainerComponent, region: BlockSource, item: var ItemInstance, face: int32, count: int32): bool {.impl: "containercomponent_addItemV2".} =
  let size = self.container.getContainerSize()
  var i = 0'i32
  if size != 0:
    while true:
      if self.tryMoveInItem(region, item, i, face, count):
        return true
      inc i
      if i == size:
        break
  false

proc setItem(self: ContainerComponent, item: var ItemInstance, slot: int32): bool {.impl: "containercomponent_setItem".} =
  if not item.isNull():
    let size = self.container.getContainerSize()
    if slot > -1 and slot < size:
      self.container.setItem(slot, item)
  false

proc countItemsOfType(self: ContainerComponent, item: ItemInstance): int32 {.impl: "containercomponent_countItemsOfType".} =
  let size = self.container.getContainerSize()
  var total = 0'i32
  if size != 0:
    var i = 0'i32
    while true:
      let slotItem = self.container.getItem(i)
      if not slotItem.isNull():
        let id = item.getId()
        let aux = uint16(item.getAuxValue() and 0xffff)
        if sameItemType(slotItem, id, aux):
          total += int32(slotItem.count)
      inc i
      if i == size:
        break
  total

proc removeItemsOfType(self: ContainerComponent, item: ItemInstance, count: int32) {.impl: "containercomponent_removeItemsOfType".} =
  let size = self.container.getContainerSize()
  if size != 0:
    var remaining = count
    var i = 0'i32
    while true:
      let slotItem = self.container.getItem(i)
      if not slotItem.isNull():
        let id = item.getId()
        let aux = uint16(item.getAuxValue() and 0xffff)
        if sameItemType(slotItem, id, aux):
          var taken: ItemInstance
          construct(taken, slotItem)
          var n = int32(taken.count)
          if remaining < n:
            n = remaining
          taken.remove(n)
          self.container.setItem(i, taken)
          remaining -= n
          if remaining < 1:
            return
      inc i
      if i == size:
        break

proc destruct(self: ContainerComponent) {.impl: "containercomponent_destruct".} =
  self.container = nil
