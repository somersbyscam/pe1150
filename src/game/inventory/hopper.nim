import api

template storeCount(it: var ItemInstance, n: int32) =
  it.count = min(uint8(n and 0xff), it.getMaxStackSize())

template present(it: ItemInstance): bool =
  it.valid and it.item != nil and not it.isNull()

proc ownerOf(c: Container): BlockEntity =
  if c of BlockEntityContainer:
    return BlockEntityContainer(c).owner
  if c of BlockEntityFillingContainer:
    return BlockEntityFillingContainer(c).owner
  nil

proc containerOf(be: BlockEntity): Container =
  case be.getType()
  of betFurnace: FurnaceBlockEntity(be).container
  of betChest, betShulkerBox: ChestBlockEntity(be).container
  of betBrewingStand: BrewingStandBlockEntity(be).container
  of betDispenser, betDropper: DispenserBlockEntity(be).container
  of betHopper: HopperBlockEntity(be).container
  else: nil

proc markChanged(c: Container) =
  let be = ownerOf(c)
  if be != nil:
    be.setChanged()

proc construct(self: var Hopper, moveItemSpeed: int32, isEntity: bool) {.impl: "hopper_construct".} =
  self.cooldownTime = -1
  self.unk04 = false
  self.isEntity = isEntity
  self.moveItemSpeed = moveItemSpeed

proc addItem(self: var Hopper, container: Container, itemEntity: ItemEntity): bool {.impl: "hopper_addItem".} =
  if itemEntity.item.isNull() or itemEntity.item.count == 0:
    return false
  let region = itemEntity.getRegion()
  let count = int32(itemEntity.item.count)
  let size = container.getContainerSize()
  var i = 0'i32
  while i != size:
    if self.tryMoveInItem(region, container, itemEntity.item, i, -1, count):
      if itemEntity.item.count == 0:
        itemEntity.remove()
      return true
    inc i
  false

proc addItem(self: var Hopper, region: BlockSource, container: Container, item: var ItemInstance, face: int32, count: int32): bool {.impl: "hopper_addItemV2".} =
  let size = container.getContainerSize()
  var i = 0'i32
  while i != size:
    if self.tryMoveInItem(region, container, item, i, face, count):
      return true
    inc i
  false

proc tryMoveInItem(self: var Hopper, region: BlockSource, container: Container, item: var ItemInstance, slot: int32, face: int32, count: int32): bool {.impl: "hopper_tryMoveInItem".} =
  if not container.canPushInItem(region, slot, face, item):
    return false
  var cur = initItemInstance(container.getItem(slot))
  if not present(cur):
    var moved = initItemInstance(item)
    moved.storeCount(count and 0xff)
    container.setItem(slot, moved)
    item.remove(count)
  else:
    if not cur.isStackable(item) or cur.count == cur.getMaxStackSize():
      return false
    if int32(cur.getMaxStackSize()) < int32(cur.count) + count:
      let room = cur.getMaxStackSize() - cur.count
      cur.storeCount(int32(cur.getMaxStackSize()))
      item.remove(int32(room))
    else:
      cur.storeCount((int32(cur.count) + count) and 0xff)
      item.remove(count)
    container.setItem(slot, cur)
  case container.getContainerType()
  of ctContainer, ctBrewingStand, ctDispenser, ctDropper:
    markChanged(container)
  of ctHopper:
    let tick = region.getLevel2().getCurrentTick()
    let be = ownerOf(container)
    if be != nil:
      HopperBlockEntity(be).updateCooldownAfterMove(tick, self.moveItemSpeed)
      be.setChanged()
  else:
    discard
  container.setContainerChanged(slot)
  true

proc getItemAt(self: var Hopper, region: BlockSource, pos: Vec3): ItemEntity {.impl: "hopper_getItemAt".} =
  let box = initAABB(pos, Vec3(x: Vec3.ONE.x + pos.x, y: Vec3.ONE.y + pos.y, z: Vec3.ONE.z + pos.z))
  let found = region.getEntities(EntityType(0x40), box, nil)[]
  if found.len == 0:
    return nil
  ItemEntity(found[0].get)

proc tryMoveItems(self: var Hopper, region: BlockSource, fromContainer: Container, pos: Vec3, attachedFace: int32, canPushItems: bool): bool {.impl: "hopper_tryMoveItems".} =
  if region.getLevel2().isClientSide():
    return false
  var moved = false
  if canPushItems:
    let size = fromContainer.getContainerSize()
    var i = 0'i32
    while i != size:
      if present(fromContainer.getItem(i)):
        moved = self.pushOutItems(region, fromContainer, pos, attachedFace)
        break
      inc i
  self.unk04 = false
  if not self.isFullContainer(region, fromContainer, attachedFace):
    let pulled = self.pullInItems(region, fromContainer, pos)
    moved = moved or pulled
  if not moved:
    return false
  self.cooldownTime = self.moveItemSpeed
  true

proc isEmptyContainer(self: var Hopper, container: Container, face: int32): bool {.impl: "hopper_isEmptyContainer".} =
  let size = container.getContainerSize()
  var i = 0'i32
  while i != size:
    if present(container.getItem(i)):
      return false
    inc i
  true

proc pushOutItems(self: var Hopper, region: BlockSource, fromContainer: Container, pos: Vec3, attachedFace: int32): bool {.impl: "hopper_pushOutItems".} =
  let at = Vec3(x: float32(Facing.STEP_X[attachedFace]) + pos.x, y: float32(Facing.STEP_Y[attachedFace]) + pos.y,
    z: float32(Facing.STEP_Z[attachedFace]) + pos.z)
  let target = self.getContainerAt(region, at)
  if target == nil:
    return false
  let face = int32(Facing.OPPOSITE_FACING[attachedFace])
  if self.isFullContainer(region, target, face):
    return false
  let size = fromContainer.getContainerSize()
  var i = 0'i32
  while i != size:
    var item = initItemInstance(fromContainer.getItem(i))
    if present(item):
      let targetSize = target.getContainerSize()
      var j = 0'i32
      while j != targetSize:
        if self.tryMoveInItem(region, target, item, j, face, 1):
          case target.getContainerType()
          of ctContainer:
            if self.unk04:
              let packet = newEventPacket(nil, MinecraftEventingAchievementIds(0x34), false)
              region.getLevel2().getPacketSender().send(packet)
            markChanged(target)
          of ctBrewingStand, ctDispenser, ctDropper:
            markChanged(target)
          of ctHopper:
            let tick = region.getLevel2().getCurrentTick()
            let be = ownerOf(target)
            if be != nil:
              HopperBlockEntity(be).updateCooldownAfterMove(tick, 4)
              be.setChanged()
          else:
            discard
          fromContainer.setItem(i, item)
          target.setContainerChanged(i)
          fromContainer.setContainerChanged(i)
          return true
        inc j
    inc i
  false

proc isFullContainer(self: var Hopper, region: BlockSource, container: Container, face: int32): bool {.impl: "hopper_isFullContainer".} =
  let size = container.getContainerSize()
  var i = 0'i32
  while i != size:
    let item = initItemInstance(container.getItem(i))
    var state = true
    if item.valid and item.item != nil:
      if not item.isNull():
        if item.getMaxStackSize() <= item.count:
          state = not container.canPushInItem(region, i, face, item)
    if state:
      return false
    inc i
  true

proc pullInItems(self: var Hopper, region: BlockSource, toContainer: Container, pos: Vec3): bool {.impl: "hopper_pullInItems".} =
  let source = self.getContainerAt(region, Vec3(x: pos.x, y: pos.y + 1.0'f32, z: pos.z))
  if source != nil:
    var size = source.getContainerSize()
    var i = 0'i32
    if size == 0:
      return false
    while not present(source.getItem(i)):
      inc i
      if size == i:
        return false
    size = source.getContainerSize()
    i = 0
    while i != size:
      if self.tryTakeInItemFromSlot(region, toContainer, source, i, 0):
        return true
      inc i
    return false
  var ent: ItemEntity
  if not self.isEntity:
    ent = self.getItemAt(region, Vec3(x: pos.x, y: pos.y + 0.625'f32, z: pos.z))
  else:
    ent = self.getItemAt(region, pos)
    if ent == nil:
      ent = self.getItemAt(region, Vec3(x: pos.x, y: pos.y + 1.0'f32, z: pos.z))
  if ent == nil:
    return false
  if ent.item.isNull():
    return false
  if ent.item.count == 0:
    return false
  let entRegion = ent.getRegion()
  let count = int32(ent.item.count)
  let size = toContainer.getContainerSize()
  var i = 0'i32
  if size == 0:
    return false
  while not self.tryMoveInItem(entRegion, toContainer, ent.item, i, -1, count):
    inc i
    if size == i:
      return false
  if ent.item.count == 0:
    ent.remove()
  true

proc setCooldown(self: var Hopper, time: int32) {.impl: "hopper_setCooldown".} =
  self.cooldownTime = time

proc canPlaceItemInContainer(self: var Hopper, region: BlockSource, container: Container, item: var ItemInstance, slot: int32, face: int32): bool {.impl: "hopper_canPlaceItemInContainer".} =
  container.canPushInItem(region, slot, face, item)

proc tryTakeInItemFromSlot(self: var Hopper, region: BlockSource, toContainer: Container, fromContainer: Container, slot: int32, face: int32): bool {.impl: "hopper_tryTakeInItemFromSlot".} =
  var item = initItemInstance(fromContainer.getItem(slot))
  if not present(item):
    return false
  if not fromContainer.canPullOutItem(region, slot, face, item):
    return false
  let size = toContainer.getContainerSize()
  var i = 0'i32
  while i != size:
    if self.tryMoveInItem(region, toContainer, item, i, -1, 1):
      case fromContainer.getContainerType()
      of ctContainer, ctBrewingStand, ctDispenser, ctDropper, ctHopper:
        markChanged(fromContainer)
      of ctMinecartChest:
        self.unk04 = true
      else:
        discard
      fromContainer.setItem(slot, item)
      fromContainer.setContainerChanged(slot)
      return true
    inc i
  false

proc canTakeItemFromContainer(self: var Hopper, region: BlockSource, container: Container, item: var ItemInstance, slot: int32, face: int32): bool {.impl: "hopper_canTakeItemFromContainer".} =
  container.canPullOutItem(region, slot, face, item)

proc getSourceContainer(self: var Hopper, region: BlockSource, pos: Vec3): Container {.impl: "hopper_getSourceContainer".} =
  self.getContainerAt(region, Vec3(x: pos.x, y: pos.y + 1.0'f32, z: pos.z))

proc getAttachedContainer(self: var Hopper, region: BlockSource, pos: Vec3, face: int32): Container {.impl: "hopper_getAttachedContainer".} =
  self.getContainerAt(region, Vec3(x: float32(Facing.STEP_X[face]) + pos.x, y: float32(Facing.STEP_Y[face]) + pos.y,
    z: float32(Facing.STEP_Z[face]) + pos.z))

proc getContainerAt(self: var Hopper, region: BlockSource, pos: Vec3): Container {.impl: "hopper_getContainerAt".} =
  let be = region.getBlockEntity(initBlockPos(pos))
  if be != nil:
    case be.getType()
    of betFurnace, betChest, betBrewingStand, betDispenser, betHopper, betDropper, betShulkerBox:
      return containerOf(be)
    else:
      discard
  let box = initAABB(pos, Vec3(x: Vec3.ONE.x + pos.x, y: Vec3.ONE.y + pos.y, z: Vec3.ONE.z + pos.z))
  let found = region.getEntities(nil, box)[]
  for e in found:
    let comp = e.getContainerComponent()
    if comp != nil and comp.canBeSiphonedFrom():
      return comp.container
  nil

proc isOnCooldown(self: var Hopper): bool {.impl: "hopper_isOnCooldown".} =
  self.cooldownTime > 0

proc setMoveItemSpeed(self: var Hopper, speed: int32) {.impl: "hopper_setMoveItemSpeed".} =
  self.moveItemSpeed = speed
