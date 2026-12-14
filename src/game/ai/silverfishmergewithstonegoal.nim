import api
import aitypes

proc construct(self: SilverfishMergeWithStoneGoal, silverfish: Silverfish) {.impl: "silverfishmergewithstonegoal_construct".} =
  construct(RandomStrollGoal(self), silverfish, 1.0'f32, 10, 7)
  self.silverfish = silverfish
  self.unk28 = 0
  self.unk2c = false

proc canUse(self: SilverfishMergeWithStoneGoal): bool {.impl: "silverfishmergewithstonegoal_canUse".} =
  if not self.silverfish.getTarget().isNil:
    return false
  if self.silverfish.getNavigation().isNil:
    return false
  if not self.silverfish.getNavigation().isDone():
    return false
  let mob = self.silverfish
  if mob.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):
    if mob.random.genrand_int32() mod 10'u32 == 0:
      let region = self.silverfish.getRegion()
      self.unk28 = cast[int32](mob.random.genrand_int32() mod 6'u32)
      let m = self.silverfish
      let base = BlockPos(x: ifloor(m.pos.x), y: ifloor(m.pos.y + 0.5'f32), z: ifloor(m.pos.z))
      let fb = region.getBlockAndData(base.neighbor(cast[int8](self.unk28 and 0xff)))
      if MonsterEggBlock.isCompatibleHostBlock(int32(fb.id.value), int32(fb.data)):
        self.unk2c = true
        return true
  self.unk2c = false
  RandomStrollGoal_canUse(self)

proc canContinueToUse(self: SilverfishMergeWithStoneGoal): bool {.impl: "silverfishmergewithstonegoal_canContinueToUse".} =
  if self.unk2c:
    return false
  RandomStrollGoal_canContinueToUse(self)

proc start(self: SilverfishMergeWithStoneGoal) {.impl: "silverfishmergewithstonegoal_start".} =
  if not self.unk2c:
    RandomStrollGoal_start(self)
    return
  let mob = self.silverfish
  let region = mob.getRegion()
  let level = mob.getLevel()
  let base = BlockPos(x: ifloor(mob.pos.x), y: ifloor(mob.pos.y + 0.5'f32), z: ifloor(mob.pos.z))
  let p = base.neighbor(cast[int8](self.unk28 and 0xff))
  let fb = region.getBlockAndData(p)
  if MonsterEggBlock.isCompatibleHostBlock(int32(fb.id.value), int32(fb.data)):
    let data = MonsterEggBlock.getDataForHostBlock(int32(fb.id.value), int32(fb.data))
    discard region.setBlockAndData(p, Block.mMonsterStoneEgg.blockId, uint8(data), 3, mob)
    if not level.isClientSide():
      level.broadcastEntityEvent(mob, EntityEvent(0x1b), 0)
    mob.remove()

proc appendDebugInfo(self: SilverfishMergeWithStoneGoal, info: var string) {.impl: "silverfishmergewithstonegoal_appendDebugInfo".} =
  info.add "SilverfishMergeWithStone"

proc destruct(self: SilverfishMergeWithStoneGoal) {.impl: "silverfishmergewithstonegoal_destruct".} =
  Goal_destruct(self)
