import gamemath
import api
import aitypes

proc construct(self: GuardianAttackGoal, guardian: Guardian) {.impl: "guardianattackgoal_construct".} =
  construct(Goal(self))
  self.guardian = guardian
  self.attackTime = 0
  self.setRequiredControlFlags(3)

proc destruct(self: GuardianAttackGoal) {.impl: "guardianattackgoal_destruct".} =
  self.guardian.setTarget(nil)
  self.guardian.setAttackTime(0)
  Goal_destruct(self)

proc canUse(self: GuardianAttackGoal): bool {.impl: "guardianattackgoal_canUse".} =
  let t = self.guardian.getTarget()
  if t.isNil:
    return false
  if not t.isAlive():
    return false
  not self.guardian.getNavigation().isNil

proc canContinueToUse(self: GuardianAttackGoal): bool {.impl: "guardianattackgoal_canContinueToUse".} =
  let t = self.guardian.getTarget()
  if t.isNil:
    return false
  let p = t.pos
  if not Goal_canContinueToUse(self):
    return false
  if self.guardian.isElder():
    return true
  9.0'f32 < self.guardian.distanceToSqr(p)

proc start(self: GuardianAttackGoal) {.impl: "guardianattackgoal_start".} =
  self.attackTime = -10
  self.guardian.getNavigation().stop()
  self.guardian.getLookControl().setLookAt(self.guardian.getTarget(), 90.0'f32, 90.0'f32)

proc stop(self: GuardianAttackGoal) {.impl: "guardianattackgoal_stop".} =
  self.guardian.setTarget(nil)
  self.guardian.setAttackTime(0)

proc tick(self: GuardianAttackGoal) {.impl: "guardianattackgoal_tick".} =
  let mob = self.guardian
  let target = mob.getTarget()
  mob.getNavigation().stop()
  mob.getLookControl().setLookAt(target, 90.0'f32, 90.0'f32)
  if not mob.canSee(target):
    mob.setTarget(nil)
    return
  inc self.attackTime
  if self.attackTime == 0:
    mob.getLevel().broadcastEntityEvent(mob, EntityEvent(0x1c), 0)
  elif self.attackTime >= mob.getAttackDuration():
    let attack = mob.description.attack
    if not attack.isNil:
      let dmg = attack.damage.getValue(mob.random)
      let source = newEntityDamageByEntitySource(mob, EntityDamageCause(2))
      discard target.hurt(source, ftrunc(dmg), true, false)
      mob.setTarget(nil)
      mob.setAttackTime(0)
  Goal_tick(self)

proc appendDebugInfo(self: GuardianAttackGoal, info: var string) {.impl: "guardianattackgoal_appendDebugInfo".} =
  info.add "GuardianAttack"
