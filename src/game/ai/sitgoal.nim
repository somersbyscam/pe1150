import api

proc construct(self: SitGoal, mob: Mob) {.impl: "sitgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(5)

proc canUse(self: SitGoal): bool {.impl: "sitgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  self.mob.isSitting()

proc start(self: SitGoal) {.impl: "sitgoal_start".} =
  self.mob.getNavigation().stop()

proc stop(self: SitGoal) {.impl: "sitgoal_stop".} =
  discard

proc appendDebugInfo(self: SitGoal, info: var string) {.impl: "sitgoal_appendDebugInfo".} =
  info.add "Sit"

proc destruct(self: SitGoal) {.impl: "sitgoal_destruct".} =
  Goal_destruct(self)
