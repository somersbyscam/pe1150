import api
import aitypes

proc construct(self: SlimeFloatGoal, mob: Mob) {.impl: "slimefloatgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(5)

proc canUse(self: SlimeFloatGoal): bool {.impl: "slimefloatgoal_canUse".} =
  if self.mob.getJumpControl().isNil:
    return false
  if self.mob.getMoveControl().isNil:
    return false
  if self.mob.isInWater():
    return true
  self.mob.isInLava()

proc tick(self: SlimeFloatGoal) {.impl: "slimefloatgoal_tick".} =
  if not (nextFloat01(self.mob.random) >= 0.8'f32):
    self.mob.getJumpControl().jump()
  self.mob.getMoveControl().setSpeedModifier(1.2'f32)

proc appendDebugInfo(self: SlimeFloatGoal, info: var string) {.impl: "slimefloatgoal_appendDebugInfo".} =
  info.add "SlimeFloat"

proc destruct(self: SlimeFloatGoal) {.impl: "slimefloatgoal_destruct".} =
  Goal_destruct(self)
