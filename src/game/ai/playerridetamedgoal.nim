import api

proc construct(self: PlayerRideTamedGoal, mob: Mob) {.impl: "playerridetamedgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(3)

proc canUse(self: PlayerRideTamedGoal): bool {.impl: "playerridetamedgoal_canUse".} =
  if self.mob.riders.len == 0:
    return false
  self.mob.isTame()

proc canContinueToUse(self: PlayerRideTamedGoal): bool {.impl: "playerridetamedgoal_canContinueToUse".} =
  if self.mob.riders.len == 0:
    return false
  self.mob.isTame()

proc start(self: PlayerRideTamedGoal) {.impl: "playerridetamedgoal_start".} =
  discard

proc tick(self: PlayerRideTamedGoal) {.impl: "playerridetamedgoal_tick".} =
  discard

proc appendDebugInfo(self: PlayerRideTamedGoal, info: var string) {.impl: "playerridetamedgoal_appendDebugInfo".} =
  info.add "PlayerRiderGoal"

proc destruct(self: PlayerRideTamedGoal) {.impl: "playerridetamedgoal_destruct".} =
  Goal_destruct(self)
