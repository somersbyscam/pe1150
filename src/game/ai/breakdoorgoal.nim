import api
import aitypes

proc construct(self: BreakDoorGoal, mob: Mob) {.impl: "breakdoorgoal_construct".} =
  construct(DoorInteractGoal(self), mob)
  self.doorBreakTime = 240
  self.unk34 = -1
  self.breaker = mob
  self.setRequiredControlFlags(1)

proc canUse(self: BreakDoorGoal): bool {.impl: "breakdoorgoal_canUse".} =
  if not DoorInteractGoal_canUse(self):
    return false
  if not self.doorBlock.isNil and self.unk19:
    return false
  if not self.breaker.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):
    return false
  if self.breaker.getTarget().isNil:
    return false
  self.breaker.getLastHurtByMob().isNil

proc start(self: BreakDoorGoal) {.impl: "breakdoorgoal_start".} =
  DoorInteractGoal_start(self)
  self.breakTime = 0
  if int32(self.breaker.getLevel().getDifficulty()) == 3:
    let p = Vec3(x: float32(self.doorPos.x), y: float32(self.doorPos.y), z: float32(self.doorPos.z))
    self.breaker.getLevel().broadcastLevelEvent(LevelEvent(0xe10), p,
      ifloor(65535.0'f32 / float32(self.doorBreakTime)), nil)

proc getBreakRate(self: BreakDoorGoal): float32 {.impl: "breakdoorgoal_getBreakRate".} =
  1.0'f32 / self.doorBreakTime.float32

proc stop(self: BreakDoorGoal) {.impl: "breakdoorgoal_stop".} =
  Goal_stop(self)
  if int32(self.breaker.getLevel().getDifficulty()) == 3:
    let p = Vec3(x: float32(self.doorPos.x), y: float32(self.doorPos.y), z: float32(self.doorPos.z))
    self.breaker.getLevel().broadcastLevelEvent(LevelEvent(0xe11), p, 0, nil)

proc canContinueToUse(self: BreakDoorGoal): bool {.impl: "breakdoorgoal_canContinueToUse".} =
  if self.breaker.getTarget().isNil:
    return false
  if not self.breaker.getLastHurtByMob().isNil:
    return false
  if self.doorBreakTime < self.breakTime:
    return false
  let p = Vec3(x: float32(self.doorPos.x), y: float32(self.doorPos.y), z: float32(self.doorPos.z))
  if 4.0'f32 <= self.breaker.distanceToSqr(p):
    return false
  if self.doorBlocksPath():
    return true
  self.unk19

proc tick(self: BreakDoorGoal) {.impl: "breakdoorgoal_tick".} =
  DoorInteractGoal_tick(self)
  let mob = self.breaker
  if mob.getLevel().getRandom().genrand_int32() mod 20'u32 == 0:
    mob.getLevel().broadcastDimensionEvent(mob.getRegion(), LevelEvent(0x3f2), self.doorPos.center(), 0, nil)
  inc self.breakTime

  let progress = ftrunc(float32(self.breakTime) * 10.0'f32 * float32(self.doorBreakTime))
  if progress != self.unk34:
    self.unk34 = progress
  if self.breakTime == self.doorBreakTime and int32(mob.getLevel().getDifficulty()) == 3:
    discard mob.getRegion().removeBlock(self.doorPos)
    let c = self.doorPos.center()
    mob.getLevel().broadcastDimensionEvent(mob.getRegion(), LevelEvent(0x3f4), c, 0, nil)
    mob.getLevel().broadcastDimensionEvent(mob.getRegion(), LevelEvent(0x7d1), c,
      int32(self.doorBlock.blockId.value), nil)

proc appendDebugInfo(self: BreakDoorGoal, info: var string) {.impl: "breakdoorgoal_appendDebugInfo".} =
  info.add "BreakDoor"

proc destruct(self: BreakDoorGoal) {.impl: "breakdoorgoal_destruct".} =
  Goal_destruct(self)
