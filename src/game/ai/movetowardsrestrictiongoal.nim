import api

proc construct(self: MoveTowardsRestrictionGoal, mob: Mob, speed: float32) {.impl: "movetowardsrestrictiongoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.wantedPos = default(Vec3)
  self.speed = speed
  self.setRequiredControlFlags(1)

proc canUse(self: MoveTowardsRestrictionGoal): bool {.impl: "movetowardsrestrictiongoal_canUse".} =
  let mob = self.mob
  if mob.getNavigation().isNil:
    return false
  if mob.isWithinRestriction():
    return false
  if mob.hasCategory(EntityCategory(0x1000)) and mob.isInLove():
    return false
  var pos = Vec3(x: 0, y: 0, z: 0)
  let c = mob.getRestrictCenter()
  if not RandomPos.getPosTowards(pos, mob, 16, 7, Vec3(x: float32(c.x), y: float32(c.y), z: float32(c.z))):
    return false
  self.wantedPos = pos
  true

proc canContinueToUse(self: MoveTowardsRestrictionGoal): bool {.impl: "movetowardsrestrictiongoal_canContinueToUse".} =
  not self.mob.getNavigation().isDone()

proc start(self: MoveTowardsRestrictionGoal) {.impl: "movetowardsrestrictiongoal_start".} =
  discard self.mob.getNavigation().moveTo(self.wantedPos, self.speed)

proc appendDebugInfo(self: MoveTowardsRestrictionGoal, info: var string) {.impl: "movetowardsrestrictiongoal_appendDebugInfo".} =
  info.add "MoveTowardsRestriction"

proc destruct(self: MoveTowardsRestrictionGoal) {.impl: "movetowardsrestrictiongoal_destruct".} =
  Goal_destruct(self)
