import api

proc construct(self: RunAroundLikeCrazyGoal, mob: Mob, speed: float32) {.impl: "runaroundlikecrazygoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.wantedPos = default(Vec3)
  self.speed = speed
  self.setRequiredControlFlags(1)

proc canUse(self: RunAroundLikeCrazyGoal): bool {.impl: "runaroundlikecrazygoal_canUse".} =
  let mob = self.mob
  if mob.getNavigation().isNil:
    return false
  if mob.isTame():
    return false
  if mob.riders.len == 0:
    return false
  var pos = Vec3(x: 0, y: 0, z: 0)
  if not RandomPos.getPos(pos, mob, 5, 4):
    return false
  if not mob.riders[0].hasType(EntityType(0x13f)):
    return false
  self.wantedPos = pos
  true

proc start(self: RunAroundLikeCrazyGoal) {.impl: "runaroundlikecrazygoal_start".} =
  discard self.mob.getNavigation().moveTo(self.wantedPos, self.speed)

proc canContinueToUse(self: RunAroundLikeCrazyGoal): bool {.impl: "runaroundlikecrazygoal_canContinueToUse".} =
  if self.mob.getNavigation().isDone():
    return false
  self.mob.riders.len != 0

proc destruct(self: RunAroundLikeCrazyGoal) {.impl: "runaroundlikecrazygoal_destruct".} =
  Goal_destruct(self)

proc appendDebugInfo(self: RunAroundLikeCrazyGoal, info: var string) {.impl: "runaroundlikecrazygoal_appendDebugInfo".} =
  info.add "RunAroundLikeCrazy"
