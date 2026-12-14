import api
import game/entity/entitytypes

proc construct(self: MoveTowardsTargetGoal, mob: Mob, speed: float32, within: float32) {.impl: "movetowardstargetgoal_construct".} =
  construct(Goal(self))
  self.target = initTempEPtr[Entity]()
  self.wantedPos = default(Vec3)
  self.speed = speed
  self.within = within
  self.mob = mob
  self.setRequiredControlFlags(1)

proc canUse(self: MoveTowardsTargetGoal): bool {.impl: "movetowardstargetgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  self.target.set(self.mob.getTarget())
  let t = self.target.lock()
  if t.isNil:
    return false
  if t.distanceToSqr(self.mob) > self.within * self.within:
    return false
  var pos = Vec3(x: 0, y: 0, z: 0)
  if not RandomPos.getPosTowards(pos, self.mob, 16, 7, t.pos):
    return false
  self.wantedPos = pos
  true

proc canContinueToUse(self: MoveTowardsTargetGoal): bool {.impl: "movetowardstargetgoal_canContinueToUse".} =
  let t = self.target.lock()
  if t.isNil:
    return false
  if self.mob.getNavigation().isDone():
    return false
  if not t.isAlive():
    return false
  not (t.distanceToSqr(self.mob) >= self.within * self.within)

proc stop(self: MoveTowardsTargetGoal) {.impl: "movetowardstargetgoal_stop".} =
  self.target.unset()

proc start(self: MoveTowardsTargetGoal) {.impl: "movetowardstargetgoal_start".} =
  discard self.mob.getNavigation().moveTo(self.wantedPos, self.speed)

proc appendDebugInfo(self: MoveTowardsTargetGoal, info: var string) {.impl: "movetowardstargetgoal_appendDebugInfo".} =
  info.add "MoveTowardsTarget"

proc destruct(self: MoveTowardsTargetGoal) {.impl: "movetowardstargetgoal_destruct".} =
  self.target.unset()
  Goal_destruct(self)
