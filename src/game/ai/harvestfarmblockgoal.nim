import api

proc construct(self: HarvestFarmBlockGoal, mob: Mob, speed: float32) {.impl: "harvestfarmblockgoal_construct".} =
  construct(MoveToBlockGoal(self), mob, speed, 16, 1.5)
  self.unk34 = false
  self.unk35 = false
  self.unk38 = 0

proc isFarmSeed(item: ItemInstance): bool {.raises: [].} =
  if item.isNull() or item.count == 0 or item.item.isNil:
    return false
  item.item == Item.mSeeds_wheat or item.item == Item.mPotato or item.item == Item.mCarrot or
    item.item == Item.mSeeds_beetroot

proc canUse(self: HarvestFarmBlockGoal): bool {.impl: "harvestfarmblockgoal_canUse".} =
  if self.mob.getContainerComponent().isNil:
    return false
  if self.mob.getNavigation().isNil:
    return false
  if self.nextStartTick > 0:
    dec self.nextStartTick
    return false
  self.nextStartTick = cast[int32](self.mob.random.genrand_int32() mod 100'u32)
  if not self.mob.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):
    return false
  self.unk38 = -1
  self.unk34 = self.findInventorySlotForFarmSeeds() >= 0
  self.unk35 = Entity(self.mob).wantsMoreFood()
  if not MoveToBlockGoal_findNearestBlock(self):
    return false
  let above = BlockPos(x: self.blockPos.x, y: self.blockPos.y + 1, z: self.blockPos.z)
  let blk = self.mob.getRegion().getBlock(above)
  if self.unk34 and blk.isType(Block.mAir):
    self.unk38 = 1
    return true
  if not self.unk35:
    return false
  if not blk.isCropBlock():
    return false
  if cast[uint32](self.unk38 +% 1) > 1'u32:
    return false
  if self.mob.getRegion().getBlockAndData(above).data == BushBlock.MAX_GROWTH:
    self.unk38 = 0
    return true
  false

proc findInventorySlotForFarmSeeds(self: HarvestFarmBlockGoal): int32 {.impl: "harvestfarmblockgoal_findInventorySlotForFarmSeeds".} =
  let container = self.mob.getContainerComponent().container
  let n = container.getContainerSize()
  var i = 0'i32
  while i < n:
    if isFarmSeed(container.getItem(i)):
      return i
    inc i
  -1

proc canContinueToUse(self: HarvestFarmBlockGoal): bool {.impl: "harvestfarmblockgoal_canContinueToUse".} =
  if self.unk38 < 0: false
  else: MoveToBlockGoal_canContinueToUse(self)

proc start(self: HarvestFarmBlockGoal) {.impl: "harvestfarmblockgoal_start".} =
  MoveToBlockGoal_start(self)

proc stop(self: HarvestFarmBlockGoal) {.impl: "harvestfarmblockgoal_stop".} =
  Goal_stop(self)

proc tick(self: HarvestFarmBlockGoal) {.impl: "harvestfarmblockgoal_tick".} =
  MoveToBlockGoal_tick(self)
  let look = self.mob.getLookControl()
  let at = Vec3(x: float32(self.blockPos.x) + 0.5'f32, y: float32(self.blockPos.y) + 1.0'f32,
    z: float32(self.blockPos.z) + 0.5'f32)
  look.setLookAt(at, 10.0'f32, self.mob.getMaxHeadXRot())
  if not self.isReachedTarget():
    return
  let region = self.mob.getRegion()
  let level = self.mob.getLevel()
  let above = BlockPos(x: self.blockPos.x, y: self.blockPos.y + 1, z: self.blockPos.z)
  let fb = region.getBlockAndData(above)
  let blk = region.getBlock(above)
  block done:
    if self.unk38 == 0:
      if blk.isCropBlock() and fb.data == BushBlock.MAX_GROWTH:
        discard level.destroyBlock(region, above, true)
        break done
    if self.unk38 == 1 and fb.id.value == BlockID.AIR.value:
      let container = self.mob.getContainerComponent().container
      let n = container.getContainerSize()
      var slot = -1'i32
      var i = 0'i32
      while i < n:
        if isFarmSeed(container.getItem(i)):
          slot = i
          break
        inc i
      if slot < 0:
        self.unk38 = -1
        self.nextStartTick = 0
        return
      let held = self.mob.getContainerComponent().container
      var seed = initItemInstance(held.getItem(slot))
      var crop: Block = nil
      if seed.item == Item.mSeeds_wheat:
        crop = Block.mWheatCrop
      elif seed.item == Item.mPotato:
        crop = Block.mPotatoCrop
      elif seed.item == Item.mCarrot:
        crop = Block.mCarrotCrop
      elif seed.item == Item.mSeeds_beetroot:
        crop = Block.mBeetrootCrop
      if not crop.isNil:
        discard region.setBlockAndData(above, FullBlock(id: crop.blockId, data: 0), 3, nil)
      seed.remove(1)
      held.setItem(slot, seed)
  self.unk38 = -1
  self.nextStartTick = 10

proc appendDebugInfo(self: HarvestFarmBlockGoal, info: var string) {.impl: "harvestfarmblockgoal_appendDebugInfo".} =
  info.add "HarvestFarmBlock"
  case self.unk38
  of 1: info.add "[SOW]"
  of 0: info.add "[REAP]"
  of -1: info.add "[none]"
  else: discard
  if self.unk38 != -1:
    discard self.mob.getPos()
    discard self.mob.getHeadHeight()

proc isValidTarget(self: HarvestFarmBlockGoal, region: BlockSource, pos: BlockPos): bool {.impl: "harvestfarmblockgoal_isValidTarget".} =
  if not region.getBlock(pos).isType(Block.mFarmland):
    return false
  let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  let blk = region.getBlock(above)
  if self.unk34 and blk.isType(Block.mAir):
    return true
  if not self.unk35:
    return false
  if not blk.isCropBlock():
    return false
  if cast[uint32](self.unk38 +% 1) > 1'u32:
    return false
  region.getBlockAndData(above).data == BushBlock.MAX_GROWTH

proc destruct(self: HarvestFarmBlockGoal) {.impl: "harvestfarmblockgoal_destruct".} =
  Goal_destruct(self)
