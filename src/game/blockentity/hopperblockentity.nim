import api
import game/blockentity/blockentitycontainer

proc construct(self: HopperBlockEntity, pos: BlockPos) {.impl: "hopperblockentity_construct".} =
  construct(BlockEntity(self), betHopper, pos, "Hopper")
  let owned = BlockEntityContainer(owner: self)
  construct(Container(owned), ctHopper)
  self.container = owned
  construct(self.hopper, 4, false)
  for i in 0 ..< 5:
    self.items[i] = initItemInstance()
  self.lastTick = Tick(t: 0)
  var i = 0'i32
  while i < self.getContainerSize():
    self.items[i].setNull()
    inc i

proc initItems(self: HopperBlockEntity) {.impl: "hopperblockentity_initItems".} =
  var i = 0'i32
  while i < self.getContainerSize():
    self.items[i].setNull()
    inc i

proc tick(self: HopperBlockEntity, region: BlockSource) {.impl: "hopperblockentity_tick".} =
  BlockEntity_tick(self, region)
  if not region.getLevel2().isClientSide():
    if region.getDimension2().isRedstoneTick():
      self.tick(region, 0x32)

proc tick(self: HopperBlockEntity, region: BlockSource, face: int32) {.impl: "hopperblockentity_tickV2".} =
  let now = region.getLevel2().getCurrentTick()
  if self.lastTick.t < now.t:
    self.lastTick = now
    let cooldown = self.hopper.cooldownTime
    self.hopper.cooldownTime = cooldown -% 1
    if cooldown < 2:
      self.hopper.cooldownTime = 0
      self.ensureTickingOrder(region, face)
      let data = region.getData(self.position)
      if HopperBlock.isTurnedOn(int32(data)):
        let attached = HopperBlock.getAttachedFace(int32(region.getData(self.position)))
        if self.hopper.tryMoveItems(region, self.container, initVec3(self.position), attached, true):
          self.setChanged()

proc ensureTickingOrder(self: HopperBlockEntity, region: BlockSource, face: int32) {.impl: "hopperblockentity_ensureTickingOrder".} =
  if 0 < face:
    var order: array[3, BlockEntity]
    let below = region.getBlockEntity(BlockPos(x: self.position.x, y: self.position.y -% 1, z: self.position.z))
    if below != nil and below.isType(betHopper):
      order[0] = below
    let off = HopperBlock.getAttachedOffset(int32(region.getData(self.position)))
    let target = BlockPos(x: off.x +% self.position.x, y: off.y +% self.position.y, z: off.z +% self.position.z)
    let targetBelow = BlockPos(x: target.x, y: (off.y -% 1) +% self.position.y, z: target.z)
    let side = region.getBlockEntity(targetBelow)
    if side != nil and side.isType(betHopper):
      order[1] = side
    let chest = region.getBlockEntity(target)
    if chest != nil and chest.isType(betChest):
      if ChestBlockEntity(chest).isLargeChest():
        let paired = ChestBlockEntity(chest).getPairedChestPosition()
        let pairedBelow = region.getBlockEntity(BlockPos(x: paired.x, y: paired.y -% 1, z: paired.z))
        if pairedBelow != nil and pairedBelow.isType(betHopper):
          order[2] = pairedBelow
    let rng = addr region.getLevel2().getRandom()
    if (rng[].genrand_int32() and 1) == 0:
      swap(order[0], order[1])
    let pick = rng[].genrand_int32() mod 3
    if pick != 2:
      swap(order[int(pick)], order[2])
    for be in order:
      if be != nil:
        HopperBlockEntity(be).tick(region, face - 1)

proc load(self: HopperBlockEntity, tag: CompoundTag) {.impl: "hopperblockentity_load".} =
  BlockEntity_load(self, tag)
  self.items[0].setNull()
  self.items[1].setNull()
  self.items[2].setNull()
  let list = tag.getList("Items")
  if list != nil:
    var i = 0'i32
    while i < list.size():
      let entry = list.get(i)
      if entry.getId() == tagCompound:
        let slot = CompoundTag(entry).getByte("Slot")
        if slot < 5:
          self.items[slot] = ItemInstance.fromTag(CompoundTag(entry))
      inc i
  self.hopper.cooldownTime = tag.getInt("TransferCooldown")

proc save(self: HopperBlockEntity, tag: CompoundTag): bool {.impl: "hopperblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  let list = newListTag()
  for i in 0 ..< 5:
    if not self.items[i].isNull():
      let entry = self.items[i].save()
      entry.putByte("Slot", uint8(i))
      list.add(entry)
  tag.put("Items", list)
  tag.putInt("TransferCooldown", self.hopper.cooldownTime)
  true

proc getItem(self: HopperBlockEntity, slot: int32): var ItemInstance {.impl: "hopperblockentity_getItem".} =
  self.items[slot]

proc setItem(self: HopperBlockEntity, slot: int32, item: ItemInstance) {.impl: "hopperblockentity_setItem".} =
  discard self.items[slot].assign(item)
  self.setChanged()
  self.container.setContainerChanged(slot)

proc removeItem(self: HopperBlockEntity, slot: int32, count: int32) {.impl: "hopperblockentity_removeItem".} =
  if not self.items[slot].isNull():
    if count < int32(self.items[slot].getMaxStackSize()):
      self.items[slot].remove(count)
    else:
      self.items[slot].setNull()
    self.setChanged()
    self.container.setContainerChanged(slot)

proc getName(self: HopperBlockEntity): string {.impl: "hopperblockentity_getName".} =
  "container.hopper"

proc getContainerSize(self: HopperBlockEntity): int32 {.impl: "hopperblockentity_getContainerSize".} =
  5

proc getMaxStackSize(self: HopperBlockEntity): int32 {.impl: "hopperblockentity_getMaxStackSize".} =
  64

proc startOpen(self: HopperBlockEntity, player: Player) {.impl: "hopperblockentity_startOpen".} =
  discard

proc stopOpen(self: HopperBlockEntity, player: Player) {.impl: "hopperblockentity_stopOpen".} =
  discard

proc getLevelPos(self: HopperBlockEntity): Vec3 {.impl: "hopperblockentity_getLevelPos".} =
  initVec3(self.position)

proc countItems(self: HopperBlockEntity): int32 {.impl: "hopperblockentity_countItems".} =
  let size = self.getContainerSize()
  var i = 0'i32
  while i != size:
    let item = initItemInstance(self.getItem(i))
    if item.valid and item.item != nil:
      if not item.isNull():
        result += int32(item.count)
    inc i

proc onNeighborChanged(self: HopperBlockEntity, region: BlockSource, pos: BlockPos) {.impl: "hopperblockentity_onNeighborChanged".} =
  if not region.getLevel2().isClientSide():
    if self.isAttachedToChestAndFurnace(region):
      let furnace = self.getAttachedFurnace(region)
      if furnace != nil:
        furnace.checkForSmeltEverythingAchievement(region)

proc checkForSmeltEverythingAchievement(self: HopperBlockEntity, region: BlockSource) {.impl: "hopperblockentity_checkForSmeltEverythingAchievement".} =
  if self.isAttachedToChestAndFurnace(region):
    let furnace = self.getAttachedFurnace(region)
    if furnace != nil:
      furnace.checkForSmeltEverythingAchievement(region)

proc isAttachedToChestAndFurnace(self: HopperBlockEntity, region: BlockSource): bool {.impl: "hopperblockentity_isAttachedToChestAndFurnace".} =
  var src = self.hopper.getSourceContainer(region, initVec3(self.position))
  if src != nil and src.getContainerType() == ctFurnace:
    let face = HopperBlock.getAttachedFace(int32(region.getData(self.position)))
    let att = self.hopper.getAttachedContainer(region, initVec3(self.position), face)
    if att != nil and att.getContainerType() == ctContainer:
      return true
  let face = HopperBlock.getAttachedFace(int32(region.getData(self.position)))
  let att = self.hopper.getAttachedContainer(region, initVec3(self.position), face)
  if att == nil:
    return false
  if att.getContainerType() != ctFurnace:
    return false
  src = self.hopper.getSourceContainer(region, initVec3(self.position))
  if src == nil:
    return false
  src.getContainerType() == ctContainer

proc getAttachedFurnace(self: HopperBlockEntity, region: BlockSource): FurnaceBlockEntity {.impl: "hopperblockentity_getAttachedFurnace".} =
  let src = self.hopper.getSourceContainer(region, initVec3(self.position))
  if src != nil and src.getContainerType() == ctFurnace:
    return FurnaceBlockEntity(containerOwner(src))
  let face = HopperBlock.getAttachedFace(int32(region.getData(self.position)))
  let att = self.hopper.getAttachedContainer(region, initVec3(self.position), face)
  if att == nil or att.getContainerType() != ctFurnace:
    return nil
  FurnaceBlockEntity(containerOwner(att))

proc isAttachedToContainerType(self: HopperBlockEntity, region: BlockSource, containerType: ContainerType): bool {.impl: "hopperblockentity_isAttachedToContainerType".} =
  let face = HopperBlock.getAttachedFace(int32(region.getData(self.position)))
  let att = self.hopper.getAttachedContainer(region, initVec3(self.position), face)
  if att == nil:
    return false
  att.getContainerType() == containerType

proc isSourceOfContainerType(self: HopperBlockEntity, region: BlockSource, containerType: ContainerType): bool {.impl: "hopperblockentity_isSourceOfContainerType".} =
  let src = self.hopper.getSourceContainer(region, initVec3(self.position))
  if src == nil:
    return false
  src.getContainerType() == containerType

proc onMove(self: HopperBlockEntity) {.impl: "hopperblockentity_onMove".} =
  self.container.setContainerMoved()

proc updateCooldownAfterMove(self: HopperBlockEntity, tick: Tick, cooldown: int32) {.impl: "hopperblockentity_updateCooldownAfterMove".} =
  if self.countItems() == 1:
    self.hopper.setCooldown(cooldown +% (if self.lastTick.t < tick.t: 1'i32 else: 0'i32))

proc destruct(self: HopperBlockEntity) {.impl: "hopperblockentity_destruct".} =
  Container_destruct(self.container)
  BlockEntity_destruct(self)
