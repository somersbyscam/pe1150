import api
import game/entity/entitytypes

proc construct(self: OwnerHurtTargetGoal, mob: Mob, targetTypes: seq[MobDescriptor]) {.impl: "ownerhurttargetgoal_construct".} =
  construct(TargetGoal(self), mob, targetTypes, true, 60, false, 16.0, false)
  self.ownerHurt = initTempEPtr[Entity]()
  self.tameMob = mob
  self.unk54 = 0
  self.setRequiredControlFlags(1)

proc canUse(self: OwnerHurtTargetGoal): bool {.impl: "ownerhurttargetgoal_canUse".} =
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
  let stamp = owner.getLastHurtMobTimestamp()
  if stamp == self.unk54:
    return false
  let t = owner.getLastHurtMob()
  if t.isNil:
    return false
  if t.getEntityTypeId() == 0xb21:
    return false
  if not self.canAttack(t, false):
    return false
  self.ownerHurt.set(t)
  self.unk54 = stamp
  true

proc start(self: OwnerHurtTargetGoal) {.impl: "ownerhurttargetgoal_start".} =
  self.tameMob.setTarget(self.ownerHurt.lock())
  TargetGoal_start(self)

proc destruct(self: OwnerHurtTargetGoal) {.impl: "ownerhurttargetgoal_destruct".} =
  self.ownerHurt.unset()
  self.targetTypes = @[]
  Goal_destruct(self)
