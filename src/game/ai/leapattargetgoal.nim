import api
import gamemath
import game/entity/entitytypes
import aitypes

proc construct(self: LeapAtTargetGoal, mob: Mob, yd: float32, mustBeOnGround: bool) {.impl: "leapattargetgoal_construct".} =
  construct(Goal(self))
  self.target = initTempEPtr[Entity]()
  self.yd = yd
  self.mustBeOnGround = mustBeOnGround
  self.mob = mob
  self.setRequiredControlFlags(5)

proc canUse(self: LeapAtTargetGoal): bool {.impl: "leapattargetgoal_canUse".} =
  let target = self.mob.getTarget()
  if target.isNil:
    return false
  let d = self.mob.distanceToSqr(target)
  if 4.0'f32 <= d and not (d > 16.0'f32):
    if not self.mustBeOnGround or self.mob.onGround:
      if nextIntBound(self.mob.random, 5) == 0:
        self.target.set(target)
        if target.hasCategory(EntityCategory(1)):
          self.mob.setPersistent()
        return true
  false

proc canContinueToUse(self: LeapAtTargetGoal): bool {.impl: "leapattargetgoal_canContinueToUse".} =
  not self.mob.onGround

proc start(self: LeapAtTargetGoal) {.impl: "leapattargetgoal_start".} =
  let t = self.target.lock()
  let mob = self.mob
  let dx = t.pos.x - mob.pos.x
  let dz = t.pos.z - mob.pos.z
  let f = (1.0'f32 / sqrt(dz * dz + dx * dx)) * 0.4'f32
  mob.velocity.x = mob.velocity.x * 1.2'f32 + dx * f
  mob.velocity.z = 1.2'f32 * mob.velocity.z + f * dz
  mob.velocity.y = self.yd

proc appendDebugInfo(self: LeapAtTargetGoal, info: var string) {.impl: "leapattargetgoal_appendDebugInfo".} =
  info.add "LeapAtTarget"

proc destruct(self: LeapAtTargetGoal) {.impl: "leapattargetgoal_destruct".} =
  self.target.unset()
  Goal_destruct(self)
