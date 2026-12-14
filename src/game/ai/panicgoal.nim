import api

proc construct(self: PanicGoal, mob: Mob, speed: float32, a2: bool) {.impl: "panicgoal_construct".} =
  construct(Goal(self))
  self.speed = speed
  self.unk18 = a2
  self.mob = mob
  self.setRequiredControlFlags(1)

proc canUse(self: PanicGoal): bool {.impl: "panicgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  let attacker = self.mob.getLastHurtByMob()
  if not self.unk18 and self.mob.getLastHurtByMob().isNil and not self.mob.isOnFire() and not self.mob.isOnMagma():
    return false
  var pos = Vec3(x: 0, y: 0, z: 0)
  if attacker.isNil:
    if not RandomPos.getPos(pos, self.mob, 5, 4):
      return false
  else:
    if not RandomPos.getPosAvoid(pos, self.mob, 5, 4, attacker.getPos()):
      return false
  self.wantedPos = pos
  true

proc start(self: PanicGoal) {.impl: "panicgoal_start".} =
  discard self.mob.getNavigation().moveTo(self.wantedPos, self.speed)

proc stop(self: PanicGoal) {.impl: "panicgoal_stop".} =
  discard self.mob.getNavigation().moveTo(self.wantedPos, 1.0'f32)

proc canContinueToUse(self: PanicGoal): bool {.impl: "panicgoal_canContinueToUse".} =
  not self.mob.getNavigation().isDone()

proc appendDebugInfo(self: PanicGoal, info: var string) {.impl: "panicgoal_appendDebugInfo".} =
  info.add "Panic"

proc destruct(self: PanicGoal) {.impl: "panicgoal_destruct".} =
  Goal_destruct(self)
