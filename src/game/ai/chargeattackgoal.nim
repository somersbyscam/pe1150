import api
import aitypes

proc construct(self: ChargeAttackGoal, mob: Mob) {.impl: "chargeattackgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(3)

proc canUse(self: ChargeAttackGoal): bool {.impl: "chargeattackgoal_canUse".} =
  let mob = self.mob
  if mob.getMoveControl().isNil:
    return false
  if mob.getTarget().isNil:
    return false
  if mob.getMoveControl().hasWanted():
    return false
  if nextIntBound(mob.random, 7) == 0:
    return mob.distanceToSqr(mob.getTarget().getPos()) > 4.0'f32
  false

proc canContinueToUse(self: ChargeAttackGoal): bool {.impl: "chargeattackgoal_canContinueToUse".} =
  let mob = self.mob
  if not mob.getMoveControl().hasWanted():
    return false
  if not mob.getStatusFlag(EntityFlags(0x29)):
    return false
  if mob.getTarget().isNil:
    return false
  mob.getTarget().isAlive()

proc start(self: ChargeAttackGoal) {.impl: "chargeattackgoal_start".} =
  let mob = self.mob
  let t = mob.getTarget()
  let p = t.getPos()
  let eye = t.getEyeHeight()
  mob.getMoveControl().setWantedPosition(Vec3(x: p.x, y: p.y + eye, z: p.z), 1.0'f32)
  mob.setStatusFlag(EntityFlags(0x29), true)
  mob.getLevel().broadcastSoundEvent(mob.getRegion(), LevelSoundEvent(0x68), mob.getPos(), -1,
    EntityType(mob.getEntityTypeId()), false, false)

proc stop(self: ChargeAttackGoal) {.impl: "chargeattackgoal_stop".} =
  self.mob.setStatusFlag(EntityFlags(0x29), false)

proc tick(self: ChargeAttackGoal) {.impl: "chargeattackgoal_tick".} =
  let mob = self.mob
  let t = mob.getTarget()
  if mob.aabb.intersects(t.aabb):
    discard mob.doHurtTarget(t)
    mob.setStatusFlag(EntityFlags(0x29), false)
  else:
    if not (mob.distanceToSqr(t.getPos()) >= 9.0'f32):
      let p = t.getPos()
      let eye = t.getEyeHeight()
      mob.getMoveControl().setWantedPosition(Vec3(x: p.x, y: p.y + eye, z: p.z), 1.0'f32)

proc destruct(self: ChargeAttackGoal) {.impl: "chargeattackgoal_destruct".} =
  Goal_destruct(self)

proc appendDebugInfo(self: ChargeAttackGoal, info: var string) {.impl: "chargeattackgoal_appendDebugInfo".} =
  info.add "ChargeAttackGoal"
