import api
import game/blockentity/blockentitycontainer

proc isFuel(T: typedesc[FurnaceBlockEntity], item: ItemInstance): bool {.impl: "furnaceblockentity_isFuel".} =
  FurnaceBlockEntity.getBurnDuration(item) > 0

proc getBurnDuration(T: typedesc[FurnaceBlockEntity], item: ItemInstance): int32 {.impl: "furnaceblockentity_getBurnDuration".} =
  var r = 0'i32
  if item.valid and item.item != nil and not item.isNull():
    let id = int32(item.item.id)
    if id < 0x100:
      if Block.mBlocks[id].getMaterial().isType(MaterialType(2)):
        return 300
    r = 100
    if id != int32(Item.mStick.id):
      r = 0x640
      if id != int32(Item.mCoal.id):
        if id == int32(Item.mBucket.id) and uint16(item.getAuxValue()) == uint16(Block.mFlowingLava.blockId.value):
          return 20000
        r = 100
        block chain:
          if id == int32(Block.mSapling.blockId.value):
            break chain
          r = 16000
          if id == int32(Block.mCoalBlock.blockId.value):
            break chain
          r = 0x960
          if id == int32(Item.mBlazeRod.id):
            break chain
          r = 200
          if id == int32(Item.mBow.id) or id == int32(Item.mBowl.id):
            break chain
          if id == int32(Item.mShovel_wood.id):
            break chain
          if id == int32(Item.mHoe_wood.id) or id == int32(Item.mPickAxe_wood.id):
            break chain
          if id == int32(Item.mHatchet_wood.id):
            break chain
          if id == int32(Item.mSword_wood.id):
            break chain
          r = 0x4b0
          if id == int32(Item.mBoat.id):
            break chain
          r = 0
  r

proc isIngredient(T: typedesc[FurnaceBlockEntity], item: ItemInstance): bool {.impl: "furnaceblockentity_isIngredient".} =
  let res = FurnaceRecipes.getInstance()[].getResult(item)
  res.valid and res.item != nil and not res.isNull()

proc construct(self: FurnaceBlockEntity, pos: BlockPos) {.impl: "furnaceblockentity_construct".} =
  construct(BlockEntity(self), betFurnace, pos, "Furnace")
  let owned = BlockEntityContainer(owner: self)
  construct(Container(owned), ctFurnace)
  self.container = owned
  self.litTime = 0
  self.litDuration = 0
  self.cookTicks = 0
  self.items[0] = initItemInstance()
  self.items[1] = initItemInstance()
  self.items[2] = initItemInstance()
  self.lastFuelSource = initItemInstance()
  self.unk16c = false
  self.unk16d = false

proc destruct(self: FurnaceBlockEntity) {.impl: "furnaceblockentity_destruct".} =
  Container_destruct(self.container)
  BlockEntity_destruct(self)

proc getItem(self: FurnaceBlockEntity, slot: int32): var ItemInstance {.impl: "furnaceblockentity_getItem".} =
  self.items[slot]

proc setItem(self: FurnaceBlockEntity, slot: int32, item: ItemInstance) {.impl: "furnaceblockentity_setItem".} =
  let present = item.valid and item.item != nil and not item.isNull()
  var changed = false
  var resetCook = false
  if not (self.items[slot].valid and self.items[slot].item != nil):
    if present:
      changed = true
      resetCook = slot == 0
  else:
    let curNull = self.items[slot].isNull()
    if curNull == present:
      changed = true
      resetCook = slot == 0
    elif curNull or not present:
      changed = false
    elif not (item != self.items[slot]):
      changed = false
    else:
      changed = true
      resetCook = slot == 0 and not item.isStackable(self.items[slot])
  if resetCook:
    self.cookTicks = 0
  discard self.items[slot].assign(item)
  if self.getMaxStackSize() < int32(self.items[slot].count):
    let limit = uint8(self.getMaxStackSize())
    self.items[slot].count = min(limit, self.items[slot].getMaxStackSize())
  if changed:
    self.setChanged()
    self.slotsDirty[slot] = true
    self.container.setContainerChanged(slot)

proc resetBurnProgress(self: FurnaceBlockEntity) {.impl: "furnaceblockentity_resetBurnProgress".} =
  self.cookTicks = 0

proc removeItem(self: FurnaceBlockEntity, slot: int32, count: int32) {.impl: "furnaceblockentity_removeItem".} =
  if not self.items[slot].isNull():
    if count < int32(self.items[slot].count):
      self.items[slot].remove(count)
    else:
      self.items[slot].setNull()
    self.slotsDirty[slot] = true
  self.container.setContainerChanged(slot)

proc getName(self: FurnaceBlockEntity): string {.impl: "furnaceblockentity_getName".} =
  "furnaceScreen.header"

proc getMaxStackSize(self: FurnaceBlockEntity): int32 {.impl: "furnaceblockentity_getMaxStackSize".} =
  64

proc getContainerSize(self: FurnaceBlockEntity): int32 {.impl: "furnaceblockentity_getContainerSize".} =
  3

proc startOpen(self: FurnaceBlockEntity, player: Player) {.impl: "furnaceblockentity_startOpen".} =
  discard

proc stopOpen(self: FurnaceBlockEntity, player: Player) {.impl: "furnaceblockentity_stopOpen".} =
  discard

proc canPushInItem(self: FurnaceBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "furnaceblockentity_canPushInItem".} =
  if slot == 1:
    if face == 1:
      false
    else:
      FurnaceBlockEntity.getBurnDuration(item) > 0
  elif slot == 0:
    face == 1
  else:
    false

proc canPullOutItem(self: FurnaceBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "furnaceblockentity_canPullOutItem".} =
  if slot == 1:
    if face != 0:
      return false
    if item.getId() != int32(Item.mBucket.id):
      return false
    uint16(item.getAuxValue()) == uint16(Block.mAir.blockId.value)
  else:
    if slot != 2:
      return false
    face == 0

proc load(self: FurnaceBlockEntity, tag: CompoundTag) {.impl: "furnaceblockentity_load".} =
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
        if slot < 3:
          self.items[slot] = ItemInstance.fromTag(CompoundTag(entry))
      inc i
  self.litTime = int32(tag.getShort("BurnTime"))
  self.cookTicks = int32(tag.getShort("CookTime"))
  self.litDuration = int32(tag.getShort("BurnDuration"))

proc save(self: FurnaceBlockEntity, tag: CompoundTag): bool {.impl: "furnaceblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  tag.putShort("BurnTime", cast[int16](self.litTime and 0xffff))
  tag.putShort("CookTime", cast[int16](self.cookTicks and 0xffff))
  tag.putShort("BurnDuration", cast[int16](self.litDuration and 0xffff))
  let list = newListTag()
  for i in 0 ..< 3:
    if not self.items[i].isNull():
      let entry = self.items[i].save()
      entry.putByte("Slot", uint8(i))
      list.add(entry)
  tag.put("Items", list)
  true

proc isFinished(self: FurnaceBlockEntity): bool {.impl: "furnaceblockentity_isFinished".} =
  self.unk16c and self.unk16d

proc tick(self: FurnaceBlockEntity, region: BlockSource) {.impl: "furnaceblockentity_tick".} =
  BlockEntity_tick(self, region)
  let oldLit = self.litTime
  if 0 < oldLit:
    self.litTime = oldLit - 1
  if region.getLevel2().isClientSide():
    if oldLit < 1:
      self.unk16d = true
    return
  var burned = false
  var lit = self.litTime
  if lit == 0:
    if not self.canBurn():
      burned = false
    else:
      let fuelDuration = FurnaceBlockEntity.getBurnDuration(self.items[1])
      self.litTime = fuelDuration
      self.litDuration = fuelDuration
      if fuelDuration < 1:
        burned = false
      else:
        burned = true
        if not self.items[1].isNull():
          discard self.lastFuelSource.assign(self.items[1])
          self.lastFuelSource.count = (if self.lastFuelSource.getMaxStackSize() != 0: 1'u8 else: 0'u8)
          self.items[1].useAsFuel()
          self.container.setContainerChanged(1)
          self.slotsDirty[1] = true
    lit = self.litTime
  else:
    burned = false
  var decay = lit < 1
  if not decay:
    if not self.canBurn():
      decay = true
    else:
      let cook = self.cookTicks
      self.cookTicks = cook +% 1
      if cook +% 1 == 200:
        self.cookTicks = 0
        self.burn()
        burned = true
  if decay:
    if 0 < self.cookTicks:
      let reduced = self.cookTicks - 2
      var floor0 = 0'i32
      if -1 < reduced:
        floor0 = reduced
      var next = 200'i32
      if reduced < 0xc9:
        next = floor0
      self.cookTicks = next
  if (0 < oldLit) == (0 < self.litTime):
    if not burned:
      if oldLit < 1:
        self.unk16d = true
      return
  else:
    FurnaceBlock.setLit(0 < self.litTime, region, self.position)
  self.setChanged()

proc canBurn(self: FurnaceBlockEntity): bool {.impl: "furnaceblockentity_canBurn".} =
  if not self.items[0].valid or self.items[0].item == nil:
    return false
  if self.items[0].isNull():
    return false
  let res = FurnaceRecipes.getInstance()[].getResult(self.items[0])
  if not (res.valid and res.item != nil):
    return false
  if res.isNull():
    return false
  if not self.items[2].valid:
    return true
  result = true
  if self.items[2].item != nil:
    if not self.items[2].isNull():
      if not self.items[2].sameItemAndAux(res):
        result = false
      else:
        let outCount = self.items[2].count
        if self.getMaxStackSize() <= int32(outCount) or self.items[2].getMaxStackSize() <= outCount:
          result = self.items[2].count < res.getMaxStackSize()

proc isLit(self: FurnaceBlockEntity): bool {.impl: "furnaceblockentity_isLit".} =
  self.litTime > 0

proc burn(self: FurnaceBlockEntity) {.impl: "furnaceblockentity_burn".} =
  if not self.canBurn():
    return
  let res = FurnaceRecipes.getInstance()[].getResult(self.items[0])
  if self.items[2].isNull():
    self.items[2] = res
    self.container.setContainerChanged(2)
  else:
    if self.items[2].item != nil and res.item == self.items[2].item:
      let a = MapItem.getMapId(self.items[2])
      let b = MapItem.getMapId(res)
      if b.id == a.id:
        self.items[2].add(1)
        self.container.setContainerChanged(2)
  if self.items[0].blockObj.isType(Block.mSponge):
    if self.items[0].getAuxValue() == 1 and self.items[1].item == Item.mBucket:
      if self.items[1].getAuxValue() == 0:
        self.setItem(1, initItemInstance(Item.mBucket, 1, int32(Block.mFlowingWater.blockId.value)))
  self.items[0].remove(1)
  self.container.setContainerChanged(0)
  if self.items[0].count == 0:
    self.items[0].setNull()
  self.slotsDirty[2] = true
  self.slotsDirty[0] = true

proc getBurnProgress(self: FurnaceBlockEntity, scale: int32): int32 {.impl: "furnaceblockentity_getBurnProgress".} =
  (self.cookTicks *% scale) div 200

proc getLitProgress(self: FurnaceBlockEntity, scale: int32): int32 {.impl: "furnaceblockentity_getLitProgress".} =
  if self.litDuration == 0:
    self.litDuration = 200
  result = (self.litTime *% scale) div self.litDuration
  if scale < result:
    result = scale

proc isSlotEmpty(self: FurnaceBlockEntity, slot: int32): bool {.impl: "furnaceblockentity_isSlotEmpty".} =
  self.items[slot].isNull()

proc isSlotDirty(self: FurnaceBlockEntity, slot: int32): bool {.impl: "furnaceblockentity_isSlotDirty".} =
  self.slotsDirty[slot]

proc resetSlotsDirty(self: FurnaceBlockEntity) {.impl: "furnaceblockentity_resetSlotsDirty".} =
  self.slotsDirty = [false, false, false]

proc getLitTime(self: FurnaceBlockEntity): int32 {.impl: "furnaceblockentity_getLitTime".} =
  self.litTime

proc setLitTime(self: FurnaceBlockEntity, time: int32) {.impl: "furnaceblockentity_setLitTime".} =
  self.litTime = time

proc getLitDuration(self: FurnaceBlockEntity): int32 {.impl: "furnaceblockentity_getLitDuration".} =
  self.litDuration

proc setLitDuration(self: FurnaceBlockEntity, duration: int32) {.impl: "furnaceblockentity_setLitDuration".} =
  self.litDuration = duration

proc getTickCount(self: FurnaceBlockEntity): int32 {.impl: "furnaceblockentity_getTickCount".} =
  self.cookTicks

proc setTickCount(self: FurnaceBlockEntity, count: int32) {.impl: "furnaceblockentity_setTickCount".} =
  self.cookTicks = count

proc getLastFuelSource(self: FurnaceBlockEntity): var ItemInstance {.impl: "furnaceblockentity_getLastFuelSource".} =
  self.lastFuelSource

proc onNeighborChanged(self: FurnaceBlockEntity, region: BlockSource, pos: BlockPos) {.impl: "furnaceblockentity_onNeighborChanged".} =
  if not region.getLevel2().isClientSide():
    self.checkForSmeltEverythingAchievement(region)

proc checkForSmeltEverythingAchievement(self: FurnaceBlockEntity, region: BlockSource) {.impl: "furnaceblockentity_checkForSmeltEverythingAchievement".} =
  var count = 0'i32
  for i in 0 ..< 6:
    let off = initBlockPos(Vec3(x: float32(Facing.STEP_X[i]), y: float32(Facing.STEP_Y[i]), z: float32(Facing.STEP_Z[i])))
    let at = BlockPos(x: off.x +% self.position.x, y: off.y +% self.position.y, z: off.z +% self.position.z)
    let be = region.getBlockEntity(at)
    if be != nil:
      if be.getType() == betHopper:
        let hopper = HopperBlockEntity(be)
        if hopper.isAttachedToChestAndFurnace(region):
          if hopper.getAttachedFurnace(region) == self:
            inc count
  if 2 < count:
    let packet = newEventPacket(nil, MinecraftEventingAchievementIds(0x35), false)
    region.getLevel2().getPacketSender().send(packet)

proc getPositionOfNeighbor(self: FurnaceBlockEntity, face: int32): BlockPos {.impl: "furnaceblockentity_getPositionOfNeighbor".} =
  let off = initBlockPos(Vec3(x: float32(Facing.STEP_X[face]), y: float32(Facing.STEP_Y[face]), z: float32(Facing.STEP_Z[face])))
  BlockPos(x: off.x +% self.position.x, y: off.y +% self.position.y, z: off.z +% self.position.z)

proc onMove(self: FurnaceBlockEntity) {.impl: "furnaceblockentity_onMove".} =
  self.container.setContainerMoved()
