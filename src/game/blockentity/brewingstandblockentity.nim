import api
import game/blockentity/blockentitycontainer

proc construct(self: BrewingStandBlockEntity, pos: BlockPos) {.impl: "brewingstandblockentity_construct".} =
  construct(BlockEntity(self), betBrewingStand, pos, "BrewingStand")
  let owned = BlockEntityContainer(owner: self)
  construct(Container(owned), ctBrewingStand)
  self.container = owned
  self.brewTime = 0
  self.finished = false
  self.ingredient = nil
  for i in 0 ..< 4:
    self.items[i] = initItemInstance()

proc destruct(self: BrewingStandBlockEntity) {.impl: "brewingstandblockentity_destruct".} =
  Container_destruct(self.container)
  BlockEntity_destruct(self)

proc getItem(self: BrewingStandBlockEntity, slot: int32): var ItemInstance {.impl: "brewingstandblockentity_getItem".} =
  self.items[slot]

proc setItem(self: BrewingStandBlockEntity, slot: int32, item: ItemInstance) {.impl: "brewingstandblockentity_setItem".} =
  discard self.items[slot].assign(item)
  self.setChanged()
  self.container.setContainerChanged(slot)

proc removeItem(self: BrewingStandBlockEntity, slot: int32, count: int32) {.impl: "brewingstandblockentity_removeItem".} =
  if not self.items[slot].isNull():
    if count < int32(self.items[slot].count):
      self.items[slot].remove(count)
    else:
      self.items[slot].setNull()
  self.container.setContainerChanged(slot)

proc getName(self: BrewingStandBlockEntity): string {.impl: "brewingstandblockentity_getName".} =
  "item.brewing_stand.name"

proc getMaxStackSize(self: BrewingStandBlockEntity): int32 {.impl: "brewingstandblockentity_getMaxStackSize".} =
  64

proc getContainerSize(self: BrewingStandBlockEntity): int32 {.impl: "brewingstandblockentity_getContainerSize".} =
  4

proc startOpen(self: BrewingStandBlockEntity, player: Player) {.impl: "brewingstandblockentity_startOpen".} =
  discard

proc stopOpen(self: BrewingStandBlockEntity, player: Player) {.impl: "brewingstandblockentity_stopOpen".} =
  discard

proc canPushInItem(self: BrewingStandBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "brewingstandblockentity_canPushInItem".} =
  if slot == 0:
    if face == 1:
      PotionBrewing.isIngredient(item)
    else:
      false
  elif face == 1:
    false
  elif item.isPotionItem():
    true
  else:
    item.item == Item.mGlass_bottle

proc canPullOutItem(self: BrewingStandBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "brewingstandblockentity_canPullOutItem".} =
  face == 0 and slot >= 1 and slot <= 3

proc load(self: BrewingStandBlockEntity, tag: CompoundTag) {.impl: "brewingstandblockentity_load".} =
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
        if slot < 4:
          self.items[slot] = ItemInstance.fromTag(CompoundTag(entry))
      inc i
  self.ingredient = self.items[0].item
  self.brewTime = int32(tag.getShort("CookTime"))

proc save(self: BrewingStandBlockEntity, tag: CompoundTag): bool {.impl: "brewingstandblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  tag.putShort("CookTime", cast[int16](self.brewTime and 0xffff))
  let list = newListTag()
  for i in 0 ..< 4:
    if not self.items[i].isNull():
      let entry = self.items[i].save()
      entry.putByte("Slot", uint8(i))
      list.add(entry)
  tag.put("Items", list)
  true

proc isFinished(self: BrewingStandBlockEntity): bool {.impl: "brewingstandblockentity_isFinished".} =
  self.finished

proc tick(self: BrewingStandBlockEntity, region: BlockSource) {.impl: "brewingstandblockentity_tick".} =
  self.finished = false
  let can = self.canBrew()
  var changed = true
  if self.brewTime < 1:
    if not can or region.getLevel2().isClientSide():
      changed = false
    else:
      self.brewTime = 400
      self.ingredient = self.items[0].item
  else:
    dec self.brewTime
    if region.getLevel2().isClientSide():
      changed = false
    elif self.brewTime == 0 and can:
      self.brew()
    elif can and self.ingredient == self.items[0].item:
      changed = false
    else:
      self.brewTime = 0
  if changed:
    self.setChanged()
  BlockEntity_tick(self, region)

proc canBrew(self: BrewingStandBlockEntity): bool {.impl: "brewingstandblockentity_canBrew".} =
  if self.items[0].isNull() or self.items[0].count == 0 or not PotionBrewing.isIngredient(self.items[0]):
    return false
  for i in 1 .. 3:
    if not self.items[i].isNull() and PotionBrewing.hasMix(self.items[i], self.items[0]):
      return true
  false

proc brew(self: BrewingStandBlockEntity) {.impl: "brewingstandblockentity_brew".} =
  for i in 1 .. 3:
    self.items[i] = PotionBrewing.mix(self.items[0], self.items[i])
    if not self.items[i].isNull():
      self.items[i].setJustBrewed(true)
    self.container.setContainerChanged(int32(i))
  self.items[0].remove(1)
  self.container.setContainerChanged(0)
  self.finished = true

proc onChanged(self: BrewingStandBlockEntity, region: BlockSource) {.impl: "brewingstandblockentity_onChanged".} =
  if not region.getLevel2().isClientSide():
    let slot1 = uint8(self.items[1].isNull())
    let slot2 = uint8(not self.items[2].isNull())
    let slot3 = uint8(not self.items[3].isNull())
    let data = ((slot3 shl 2) or slot1 or (slot2 * 2)) xor 1
    discard region.setBlockAndData(self.position, FullBlock(id: Block.mBrewingStand.blockId, data: data), 2, nil)

proc getPotionSlotUsage(self: BrewingStandBlockEntity): int32 {.impl: "brewingstandblockentity_getPotionSlotUsage".} =
  let slot1 = int32(self.items[1].isNull())
  let slot2 = int32(not self.items[2].isNull())
  let slot3 = int32(not self.items[3].isNull())
  (slot1 + slot2 * 2 + slot3 * 4) xor 1

proc isSlotEmpty(self: BrewingStandBlockEntity, slot: int32): bool {.impl: "brewingstandblockentity_isSlotEmpty".} =
  self.items[slot].isNull()

proc resetFinished(self: BrewingStandBlockEntity) {.impl: "brewingstandblockentity_resetFinished".} =
  self.finished = false

proc getBrewTime(self: BrewingStandBlockEntity): int32 {.impl: "brewingstandblockentity_getBrewTime".} =
  self.brewTime

proc setBrewTime(self: BrewingStandBlockEntity, time: int32) {.impl: "brewingstandblockentity_setBrewTime".} =
  self.brewTime = time

proc getFinished(self: BrewingStandBlockEntity): bool {.impl: "brewingstandblockentity_getFinished".} =
  self.finished

proc setFinished(self: BrewingStandBlockEntity, finished: bool) {.impl: "brewingstandblockentity_setFinished".} =
  self.finished = finished

proc getIngredient(self: BrewingStandBlockEntity): Item {.impl: "brewingstandblockentity_getIngredient".} =
  self.ingredient

proc setIngredient(self: BrewingStandBlockEntity, item: Item) {.impl: "brewingstandblockentity_setIngredient".} =
  self.ingredient = item

proc onMove(self: BrewingStandBlockEntity) {.impl: "brewingstandblockentity_onMove".} =
  self.container.setContainerMoved()
