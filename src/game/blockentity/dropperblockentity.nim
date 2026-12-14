import api
import game/blockentity/blockentitycontainer

proc construct(self: DropperBlockEntity, pos: BlockPos) {.impl: "dropperblockentity_construct".} =
  construct(DispenserBlockEntity(self), pos, betDropper)

proc construct(self: DropperBlockEntity, pos: BlockPos, `type`: BlockEntityType) {.impl: "dropperblockentity_constructV2".} =
  construct(DispenserBlockEntity(self), pos, `type`)

proc getName(self: DropperBlockEntity): string {.impl: "dropperblockentity_getName".} =
  if self.container.hasCustomName():
    self.unkac
  else:
    "container.dropper"

proc pushOutItems(self: DropperBlockEntity, region: BlockSource, container: Container) {.impl: "dropperblockentity_pushOutItems".} =
  if container == nil:
    return
  let face = DropperBlock.getAttachedFace(int32(region.getData(self.position)))
  let size = container.getContainerSize()
  if size == 0:
    return
  let opposite = int32(Facing.OPPOSITE_FACING[face])
  var i = 0'i32
  while true:
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull() and container.canPushInItem(region, i, opposite, it):
      inc i
      if size == i:
        return
    else:
      break
  let slot = self.getRandomSlot()
  if slot == -1:
    return
  var item = initItemInstance(self.getItem(slot))
  let targetSize = container.getContainerSize()
  var j = 0'i32
  while j != targetSize:
    if self.tryMoveInItem(region, container, item, j, opposite):
      self.removeItem(slot, 1)
      case container.getContainerType()
      of ctContainer, ctBrewingStand, ctDispenser, ctDropper, ctHopper:
        containerOwner(container).setChanged()
      else:
        discard
      container.setContainerChanged(slot)
      break
    inc j

proc isFullContainer(self: DropperBlockEntity, region: BlockSource, container: Container, face: int32): bool {.impl: "dropperblockentity_isFullContainer".} =
  let size = container.getContainerSize()
  var i = 0'i32
  while i != size:
    let it = container.getItem(i)
    if not (it.valid and it.item != nil) or it.isNull():
      return false
    if not container.canPushInItem(region, i, face, it):
      return false
    inc i
  true

proc addItem(self: DropperBlockEntity, region: BlockSource, container: Container, item: var ItemInstance, face: int32): bool {.impl: "dropperblockentity_addItem".} =
  let size = container.getContainerSize()
  var i = 0'i32
  while i != size:
    if self.tryMoveInItem(region, container, item, i, face):
      return true
    inc i
  false

proc getAttachedContainer(self: DropperBlockEntity, region: BlockSource): Container {.impl: "dropperblockentity_getAttachedContainer".} =
  let face = DropperBlock.getAttachedFace(int32(region.getData(self.position)))
  let base = initVec3(self.position)
  let at = Vec3(x: float32(Facing.STEP_X[face]) + base.x, y: float32(Facing.STEP_Y[face]) + base.y, z: float32(Facing.STEP_Z[face]) + base.z)
  self.getContainerAt(region, at)

proc getContainerAt(self: DropperBlockEntity, region: BlockSource, pos: Vec3): Container {.impl: "dropperblockentity_getContainerAt".} =
  let be = region.getBlockEntity(initBlockPos(pos))
  if be != nil:
    if isOwnedContainerType(be.getType()):
      return containerOfEntity(be)
  let box = initAABB(Vec3(x: pos.x + -0.5'f32, y: pos.y + -0.5'f32, z: pos.z + -0.5'f32), Vec3(x: pos.x + 0.5'f32, y: pos.y + 0.5'f32, z: pos.z + 0.5'f32))
  let found = region.getEntities(nil, box)[]
  for e in found:
    let comp = e.getContainerComponent()
    if comp != nil:
      return comp.container
  nil

proc tryMoveInItem(self: DropperBlockEntity, region: BlockSource, container: Container, item: var ItemInstance, slot: int32, face: int32): bool {.impl: "dropperblockentity_tryMoveInItem".} =
  if not container.canPushInItem(region, slot, face, item):
    return false
  var cur = initItemInstance(container.getItem(slot))
  if not (cur.valid and cur.item != nil) or cur.isNull():
    var placed = initItemInstance(item)
    placed.count = (if placed.getMaxStackSize() != 0: 1'u8 else: 0'u8)
    container.setItem(slot, placed)
  else:
    if not cur.isStackable(item) or cur.getMaxStackSize() <= cur.count:
      return false
    cur.count = min(cur.getMaxStackSize(), cur.count + 1)
    container.setItem(slot, cur)
  case container.getContainerType()
  of ctContainer, ctBrewingStand, ctDispenser, ctDropper:
    containerOwner(container).setChanged()
  of ctHopper:
    let hopper = addr HopperBlockEntity(containerOwner(container)).hopper
    if not hopper[].isOnCooldown():
      hopper[].setCooldown(4)
    containerOwner(container).setChanged()
  else:
    discard
  container.setContainerChanged(slot)
  true

proc canPlaceItemInContainer(self: DropperBlockEntity, region: BlockSource, container: Container, item: var ItemInstance, slot: int32, face: int32): bool {.impl: "dropperblockentity_canPlaceItemInContainer".} =
  container.canPushInItem(region, slot, face, item)

proc destruct(self: DropperBlockEntity) {.impl: "dropperblockentity_destruct".} =
  DispenserBlockEntity_destruct(self)
