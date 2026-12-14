import api

proc construct(self: SlimeAttackGoal, mob: Mob) {.impl: "slimeattackgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.unkc = 0
  self.setRequiredControlFlags(2)

proc canUse(self: SlimeAttackGoal): bool {.impl: "slimeattackgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  let t = self.mob.getTarget()
  if t.isNil:
    return false
  if not t.isAlive():
    return false
  if t.hasCategory(EntityCategory(1)):
    self.mob.setPersistent()
  true

proc start(self: SlimeAttackGoal) {.impl: "slimeattackgoal_start".} =
  self.unkc = 300
  Goal_start(self)

proc canContinueToUse(self: SlimeAttackGoal): bool {.impl: "slimeattackgoal_canContinueToUse".} =
  let t = self.mob.getTarget()
  if t.isNil:
    return false
  if not t.isAlive():
    return false
  let n = self.unkc
  self.unkc = n - 1
  1 < n

proc tick(self: SlimeAttackGoal) {.impl: "slimeattackgoal_tick".} =
  self.mob.lookAt(self.mob.getTarget(), 10.0'f32, 10.0'f32)
  let nav = self.mob.getNavigation()
  discard nav.moveTo(self.mob.getTarget().getPos(), 1.0'f32)

proc appendDebugInfo(self: SlimeAttackGoal, info: var string) {.impl: "slimeattackgoal_appendDebugInfo".} =
  info.add "SlimeAttack"

proc destruct(self: SlimeAttackGoal) {.impl: "slimeattackgoal_destruct".} =
  Goal_destruct(self)
