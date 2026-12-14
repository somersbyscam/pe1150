import api
import aitypes

proc construct(self: FloatGoal, mob: Mob) {.impl: "floatgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(4)

proc canUse(self: FloatGoal): bool {.impl: "floatgoal_canUse".} =
  if self.mob.getJumpControl().isNil:
    return false
  if not self.mob.isInWater() and not self.mob.isInLava():
    return false
  not self.mob.isRide()

proc tick(self: FloatGoal) {.impl: "floatgoal_tick".} =
  if not (nextFloat01(self.mob.getLevel().getRandom()) >= 0.8'f32):
    self.mob.getJumpControl().jump()
    if self.mob.isRide():
      self.mob.setJumpVelRedux(true)

proc appendDebugInfo(self: FloatGoal, info: var string) {.impl: "floatgoal_appendDebugInfo".} =
  info.add "Float"

proc destruct(self: FloatGoal) {.impl: "floatgoal_destruct".} =
  Goal_destruct(self)
