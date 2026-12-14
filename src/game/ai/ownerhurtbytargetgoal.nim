import api
import game/entity/entitytypes

proc construct(self: OwnerHurtByTargetGoal, mob: Mob, targetTypes: seq[MobDescriptor]) {.impl: "ownerhurtbytargetgoal_construct".} =
  construct(TargetGoal(self), mob, targetTypes, true, 60, false, 16.0, false)
  self.ownerHurtBy = initTempEPtr[Entity]()
  self.tameMob = mob
  self.setRequiredControlFlags(1)

proc canUse(self: OwnerHurtByTargetGoal): bool {.impl: "ownerhurtbytargetgoal_canUse".} =
  let mob = self.tameMob
  if not mob.isTame():
    return false
  if not mob.getTarget().isNil:
    return false
  if mob.isSitting():
    return false
  let owner = mob.getPlayerOwner()
  if owner.isNil:
    return false
  let attacker = owner.getLastHurtByMob()
  if not self.canAttack(attacker, false):
    return false
  self.ownerHurtBy.set(attacker)
  true

proc start(self: OwnerHurtByTargetGoal) {.impl: "ownerhurtbytargetgoal_start".} =
  self.tameMob.setTarget(self.ownerHurtBy.lock())
  TargetGoal_start(self)

proc destruct(self: OwnerHurtByTargetGoal) {.impl: "ownerhurtbytargetgoal_destruct".} =
  self.ownerHurtBy.unset()
  self.targetTypes = @[]
  Goal_destruct(self)
