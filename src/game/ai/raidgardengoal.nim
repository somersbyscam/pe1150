import api

proc construct(self: RaidGardenGoal, mob: Mob, speed: float32, searchRange: int32, goalDist: float32, a4: int32, a5: int32, a6: int32, blocks: seq[Block]) {.impl: "raidgardengoal_construct".} =
  construct(MoveToBlockGoal(self), mob, speed, searchRange, goalDist)
  self.unk34 = a4
  self.unk38 = 0
  self.unk3c = self.mob.tickCount
  self.unk40 = a6
  self.unk44 = a5
  self.blocks = @[]
  for b in blocks:
    self.blocks.add unowned(b)

proc canUse(self: RaidGardenGoal): bool {.impl: "raidgardengoal_canUse".} =
  if self.nextStartTick < 1:
    if not self.mob.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):
      return false
  MoveToBlockGoal_canUse(self)

proc canContinueToUse(self: RaidGardenGoal): bool {.impl: "raidgardengoal_canContinueToUse".} =
  if self.unk38 < self.unk34 or self.unk3c <= self.mob.tickCount:
    return self.isValidTarget(self.mob.getRegion(), self.blockPos)
  false

proc tick(self: RaidGardenGoal) {.impl: "raidgardengoal_tick".} =
  MoveToBlockGoal_tick(self)
  var v = Vec3(x: float32(self.blockPos.x), y: float32(self.blockPos.y), z: float32(self.blockPos.z))
  v.x = v.x + 0.5'f32
  v.y = v.y + 1.0'f32
  v.z = v.z + 0.5'f32
  self.mob.getLookControl().setLookAt(v, 10.0'f32, self.mob.getMaxHeadXRot())
  if not self.isReachedTarget():
    return
  if self.unk3c <= self.mob.tickCount:
    if self.unk34 <= self.unk38:
      self.unk38 = 0
    let region = self.mob.getRegion()
    let above = BlockPos(x: self.blockPos.x, y: self.blockPos.y + 1, z: self.blockPos.z)
    var fb = region.getBlockAndData(above)
    if self.isValidTarget(region, self.blockPos):
      if fb.data == 0:
        discard region.setBlock(above, Block.mAir.blockId, 2)
      else:
        fb.data = fb.data - 1
        discard region.setBlockAndData(above, fb, 2, nil)
      let at = Vec3(x: v.x + 0.5'f32, y: v.y + 0.5'f32, z: 0.5'f32 + v.z)
      self.mob.getLevel().broadcastDimensionEvent(region, LevelEvent(0x7db), at,
        int32(fb.id.value) or (int32(fb.data) shl 8), nil)
      let n = self.unk38
      self.unk38 = n + 1
      self.unk3c = self.mob.tickCount + (if n + 1 < self.unk34: self.unk40 else: self.unk44)
      return
  self.nextStartTick = 10

proc isValidTarget(self: RaidGardenGoal, region: BlockSource, pos: BlockPos): bool {.impl: "raidgardengoal_isValidTarget".} =
  if region.getBlockAndData(pos).id.value != Block.mFarmland.blockId.value:
    return false
  var fb = region.getBlockAndData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  if fb.data == 0:
    return false
  unowned(fb.getBlock()) in self.blocks

proc appendDebugInfo(self: RaidGardenGoal, info: var string) {.impl: "raidgardengoal_appendDebugInfo".} =
  info.add "RaidGardenGoal"

proc destruct(self: RaidGardenGoal) {.impl: "raidgardengoal_destruct".} =
  self.blocks = @[]
  Goal_destruct(self)
