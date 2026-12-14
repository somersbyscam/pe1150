import api

proc construct(self: SlimeKeepOnJumpingGoal, mob: Mob) {.impl: "slimekeeponjumpinggoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(5)

proc canUse(self: SlimeKeepOnJumpingGoal): bool {.impl: "slimekeeponjumpinggoal_canUse".} =
  not self.mob.getMoveControl().isNil

proc tick(self: SlimeKeepOnJumpingGoal) {.impl: "slimekeeponjumpinggoal_tick".} =
  self.mob.getMoveControl().setSpeedModifier(1.0'f32)
  self.mob.getMoveControl().setWanted(true)

proc appendDebugInfo(self: SlimeKeepOnJumpingGoal, info: var string) {.impl: "slimekeeponjumpinggoal_appendDebugInfo".} =
  info.add "SlimeKeepOnJumping"

proc destruct(self: SlimeKeepOnJumpingGoal) {.impl: "slimekeeponjumpinggoal_destruct".} =
  Goal_destruct(self)
