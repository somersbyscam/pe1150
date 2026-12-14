import api
import game/entity/entitytypes

proc init(self: MountPathingGoal, speed: float32, targetDist: float32, trackTarget: bool) {.impl: "mountpathinggoal_init".} =
  self.speed = speed
  self.targetDistSq = targetDist * targetDist
  self.trackTarget = trackTarget
  self.setRequiredControlFlags(3)
  self.unk2c = 0

proc construct(self: MountPathingGoal, mob: Mob, speed: float32, targetDist: float32, trackTarget: bool) {.impl: "mountpathinggoal_construct".} =
  construct(Goal(self))
  self.target = initTempEPtr[Entity]()
  self.mob = mob
  self.speed = speed
  self.targetDistSq = targetDist * targetDist
  self.trackTarget = trackTarget
  self.setRequiredControlFlags(3)
  self.unk2c = 0

proc destruct(self: MountPathingGoal) {.impl: "mountpathinggoal_destruct".} =
  self.target.unset()
  Goal_destruct(self)

proc canUse(self: MountPathingGoal): bool {.impl: "mountpathinggoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  if self.mob.riders.len == 0:
    return false
  let rider = self.mob.riders[0]
  if not rider.hasCategory(EntityCategory(2)):
    return false
  let t = rider.getTarget()
  if t.isNil:
    return false
  self.target.set(t)
  self.unk2c = int32(self.mob.getLevel().getRandom().genrand_int32() mod 7'u32) + 4
  self.mob.getNavigation().moveTo(self.target.lock(), self.speed)

proc canContinueToUse(self: MountPathingGoal): bool {.impl: "mountpathinggoal_canContinueToUse".} =
  if self.mob.riders.len == 0:
    return false
  let rider = self.mob.riders[0]
  if not rider.hasCategory(EntityCategory(2)):
    return false
  if rider.getTarget().isNil:
    return false
  let t = self.target.lock()
  if t.isNil:
    return false
  if not t.isAlive():
    return false
  if self.trackTarget:
    return true
  not self.mob.getNavigation().isDone()

proc start(self: MountPathingGoal) {.impl: "mountpathinggoal_start".} =
  self.unk2c = 0

proc stop(self: MountPathingGoal) {.impl: "mountpathinggoal_stop".} =
  self.target.unset()
  self.mob.getNavigation().stop()

proc tick(self: MountPathingGoal) {.impl: "mountpathinggoal_tick".} =
  let look = self.mob.getLookControl()
  look.setLookAt(self.target.lock(), 30.0'f32, 30.0'f32)
  if not self.trackTarget:
    if not self.mob.getSensing()[].canSee(self.target.lock()):
      return
  let n = self.unk2c
  self.unk2c = n - 1
  if n < 2:
    self.unk2c = int32(self.mob.getLevel().getRandom().genrand_int32() mod 7'u32) + 4
    let reach = self.getAttackReachSqr()
    let t = self.target.lock()
    let dist = self.mob.distanceToSqr(Vec3(x: t.pos.x, y: t.aabb.min.y, z: t.pos.z))
    if reach <= dist:
      discard self.mob.getNavigation().moveTo(self.target.lock(), self.speed)

proc appendDebugInfo(self: MountPathingGoal, info: var string) {.impl: "mountpathinggoal_appendDebugInfo".} =
  info.add "MountPathing"

proc getAttackReachSqr(self: MountPathingGoal): float32 {.impl: "mountpathinggoal_getAttackReachSqr".} =
  let w = self.mob.width + self.mob.width
  w * w + self.target.lock().width + self.targetDistSq
