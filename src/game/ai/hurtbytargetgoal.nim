import api

proc construct(self: HurtByTargetGoal, mob: Mob, targetTypes: seq[MobDescriptor], a2: bool, a3: bool) {.impl: "hurtbytargetgoal_construct".} =
  construct(TargetGoal(self), mob, targetTypes, false, 0, false, 16.0, a3)
  self.setRequiredControlFlags(1)

proc canUse(self: HurtByTargetGoal): bool {.impl: "hurtbytargetgoal_canUse".} =
  let attacker = self.mob.getLastHurtByMob()
  if attacker.isNil:
    return false
  self.canAttack(attacker, false)

proc start(self: HurtByTargetGoal) {.impl: "hurtbytargetgoal_start".} =
  self.mob.setTarget(self.mob.getLastHurtByMob())

proc alertOther(self: HurtByTargetGoal, other: Mob, target: Mob) {.impl: "hurtbytargetgoal_alertOther".} =
  other.setTarget(target)

proc destruct(self: HurtByTargetGoal) {.impl: "hurtbytargetgoal_destruct".} =
  TargetGoal_destruct(self)

proc appendDebugInfo(self: HurtByTargetGoal, info: var string) {.impl: "hurtbytargetgoal_appendDebugInfo".} =
  info.add "HurtByTarget"
