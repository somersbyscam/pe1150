import api
import aitypes

proc construct(self: EatBlockGoal, mob: Mob, onEat: DefinitionTrigger) {.impl: "eatblockgoal_construct".} =
  construct(Goal(self))
  self.onEat = onEat
  self.mob = mob
  self.eatAnimationTick = 0
  self.setRequiredControlFlags(7)

proc canUse(self: EatBlockGoal): bool {.impl: "eatblockgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  let level = self.mob.getLevel()
  let chance = if self.mob.isBaby(): 50'u32 else: 1000'u32
  if level.getRandom().genrand_int32() mod chance != 0:
    return false
  let x = ifloor(self.mob.pos.x)
  let y = ifloor(self.mob.pos.y)
  let z = ifloor(self.mob.pos.z)
  let fb = self.mob.getRegion().getBlockAndData(x, y, z)
  if fb.id.value == Block.mTallgrass.blockId.value and fb.data == 1:
    return true
  self.mob.getRegion().getBlockID(x, y - 1, z).value == Block.mGrass.blockId.value

proc start(self: EatBlockGoal) {.impl: "eatblockgoal_start".} =
  self.eatAnimationTick = 40
  self.mob.getLevel().broadcastEntityEvent(self.mob, EntityEvent(10), 0)
  self.mob.getNavigation().stop()

proc stop(self: EatBlockGoal) {.impl: "eatblockgoal_stop".} =
  self.eatAnimationTick = 0

proc canContinueToUse(self: EatBlockGoal): bool {.impl: "eatblockgoal_canContinueToUse".} =
  self.eatAnimationTick > 0

proc getEatAnimationTick(self: EatBlockGoal): int32 {.impl: "eatblockgoal_getEatAnimationTick".} =
  self.eatAnimationTick

proc tick(self: EatBlockGoal) {.impl: "eatblockgoal_tick".} =
  var left = self.eatAnimationTick - 1
  if left < 0:
    left = 0
  self.eatAnimationTick = left
  if left != 4:
    return
  let mob = self.mob
  let x = ifloor(mob.pos.x)
  let y = ifloor(mob.pos.y)
  let z = ifloor(mob.pos.z)
  var replacement = BlockID.AIR
  var targetY = y
  var eaten: int32
  if mob.getRegion().getBlockID(x, y, z).value == Block.mTallgrass.blockId.value and
      self.mob.getRegion().getData(x, y, z) == 1:
    eaten = int32(Block.mTallgrass.blockId.value) or 0x100
  else:
    targetY = y - 1
    let below = self.mob.getRegion().getBlockID(x, targetY, z)
    if below.value != Block.mGrass.blockId.value:
      return
    eaten = int32(below.value)
    replacement = Block.mDirt.blockId
  if self.mob.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):

    let at = Vec3(x: float32(x) + 0.5'f32, y: float32(y) + 0.5'f32, z: float32(z) + 0.5'f32)
    self.mob.getLevel().broadcastDimensionEvent(self.mob.getRegion(), LevelEvent(0x7d1), at, eaten, nil)
    discard self.mob.getRegion().setBlock(x, targetY, z, replacement, 3)
  self.mob.ate()
  var params: VariantParameterList
  params.setMobParameter("self", self.mob)
  if self.mob.getTarget() != nil:
    params.setParameter("target", self.mob.getTarget())

  discard self.mob.description[].executeTrigger(self.mob, self.onEat, params)

proc appendDebugInfo(self: EatBlockGoal, info: var string) {.impl: "eatblockgoal_appendDebugInfo".} =
  info.add "EatTile"

proc destruct(self: EatBlockGoal) {.impl: "eatblockgoal_destruct".} =
  self.onEat = default(DefinitionTrigger)
  Goal_destruct(self)
