import api
import game/entity/entitytypes

proc construct(self: FollowParentGoal, mob: Mob, speed: float32) {.impl: "followparentgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.parent = initTempEPtr[Entity]()
  self.speed = speed
  self.timeToRecalcPath = 0

proc canUse(self: FollowParentGoal): bool {.impl: "followparentgoal_canUse".} =
  let mob = self.mob
  if mob.getNavigation().isNil:
    return false
  if mob.getAge() >= 0:
    return false
  let list = mob.getRegion().getEntities(mob, mob.aabb.grow(Vec3(x: 8.0'f32, y: 4.0'f32, z: 8.0'f32)))
  var best: Entity = nil
  var minDist = 3.4028235e38'f32
  var i = 0
  while i < list[].len:
    let e = list[][i]
    inc i
    if e.getEntityTypeId() == mob.getEntityTypeId() and not e.isBaby() and e.isAlive() and not e.isRemoved():
      let d = mob.distanceToSqr(e)
      if not (d > minDist):
        best = e
        minDist = d
  if 9.0'f32 <= minDist and not best.isNil:
    self.parent.set(best)
    return true
  false

proc canContinueToUse(self: FollowParentGoal): bool {.impl: "followparentgoal_canContinueToUse".} =
  let p = self.parent.lock()
  if p.isNil:
    return false
  if not p.isAlive():
    return false
  let d = self.mob.distanceToSqr(p)
  not (d > 256.0'f32) and 9.0'f32 <= d

proc start(self: FollowParentGoal) {.impl: "followparentgoal_start".} =
  self.timeToRecalcPath = 0

proc stop(self: FollowParentGoal) {.impl: "followparentgoal_stop".} =
  self.parent.unset()

proc tick(self: FollowParentGoal) {.impl: "followparentgoal_tick".} =
  let t = self.timeToRecalcPath
  self.timeToRecalcPath = t - 1
  if t < 2:
    self.timeToRecalcPath = 10
    if not self.parent.lock().isNil:
      discard self.mob.getNavigation().moveTo(self.parent.lock(), self.speed)

proc appendDebugInfo(self: FollowParentGoal, info: var string) {.impl: "followparentgoal_appendDebugInfo".} =
  info.add "FollowParent"

proc destruct(self: FollowParentGoal) {.impl: "followparentgoal_destruct".} =
  self.parent.unset()
  Goal_destruct(self)
