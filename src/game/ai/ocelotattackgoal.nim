import api

proc construct(self: OcelotAttackGoal, mob: Mob, a1: float32, a2: float32, a3: float32) {.impl: "ocelotattackgoal_construct".} =
  construct(Goal(self))
  self.unk8 = 0
  self.target = nil
  self.mob = mob
  self.unk14 = a1
  self.unk18 = a2
  self.unk1c = a3
  self.setRequiredControlFlags(3)

proc canUse(self: OcelotAttackGoal): bool {.impl: "ocelotattackgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  let t = self.mob.getTarget()
  if t.isNil:
    return false
  self.target = t
  true

proc canContinueToUse(self: OcelotAttackGoal): bool {.impl: "ocelotattackgoal_canContinueToUse".} =
  if not self.target.isAlive():
    return false
  if self.mob.distanceToSqr(self.target) > 225.0'f32:
    return false
  if self.mob.getNavigation().isDone():
    return self.canUse()
  true

proc stop(self: OcelotAttackGoal) {.impl: "ocelotattackgoal_stop".} =
  self.target = nil
  self.mob.getNavigation().stop()

proc tick(self: OcelotAttackGoal) {.impl: "ocelotattackgoal_tick".} =
  self.mob.getLookControl().setLookAt(self.target, 30.0'f32, 30.0'f32)
  let t = self.target
  var reach = self.mob.width
  reach = reach + reach
  reach = reach * reach
  let d = self.mob.distanceToSqr(Vec3(x: t.pos.x, y: t.aabb.min.y, z: t.pos.z))
  var speed: float32
  if not (d > reach) or 16.0'f32 <= d:
    if 225.0'f32 <= d:
      speed = self.unk14
    else:
      speed = self.unk1c
  else:
    speed = self.unk18
  discard self.mob.getNavigation().moveTo(self.target, speed)
  var n = self.unk8 - 1
  if n < 0:
    n = 0
  self.unk8 = n
  if not (d > reach) and n < 1:
    self.unk8 = 0x14
    discard self.mob.doHurtTarget(self.target)

proc appendDebugInfo(self: OcelotAttackGoal, info: var string) {.impl: "ocelotattackgoal_appendDebugInfo".} =
  var copy = info
  copy.add "OcelotAttack"

proc destruct(self: OcelotAttackGoal) {.impl: "ocelotattackgoal_destruct".} =
  Goal_destruct(self)
