import api

proc isTargetGoal(self: Goal): bool {.impl: "goal_isTargetGoal".} =
  false

proc construct(self: Goal) {.impl: "goal_construct".} =
  self.requiredControlFlags = 0

proc destruct(self: Goal) {.impl: "goal_destruct".} =
  discard

proc canContinueToUse(self: Goal): bool {.impl: "goal_canContinueToUse".} =
  self.canUse()

proc canInterrupt(self: Goal): bool {.impl: "goal_canInterrupt".} =
  true

proc start(self: Goal) {.impl: "goal_start".} =
  discard

proc stop(self: Goal) {.impl: "goal_stop".} =
  discard

proc tick(self: Goal) {.impl: "goal_tick".} =
  discard

proc onPlayerDimensionChanged(self: Goal, player: Player, dimension: DimensionId) {.impl: "goal_onPlayerDimensionChanged".} =
  discard

proc setRequiredControlFlags(self: Goal, flags: int32) {.impl: "goal_setRequiredControlFlags".} =
  self.requiredControlFlags = flags

proc getRequiredControlFlags(self: Goal): int32 {.impl: "goal_getRequiredControlFlags".} =
  self.requiredControlFlags
