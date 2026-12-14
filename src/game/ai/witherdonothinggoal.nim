import api

proc construct(self: WitherDoNothingGoal, wither: WitherBoss) {.impl: "witherdonothinggoal_construct".} =
  construct(Goal(self))
  self.wither = wither
  self.setRequiredControlFlags(7)

proc canUse(self: WitherDoNothingGoal): bool {.impl: "witherdonothinggoal_canUse".} =
  0 < self.wither.getEntityDataConst().getInt(0x31)

proc appendDebugInfo(self: WitherDoNothingGoal, info: var string) {.impl: "witherdonothinggoal_appendDebugInfo".} =
  info.add "WitherDoNothingGoal"

proc destruct(self: WitherDoNothingGoal) {.impl: "witherdonothinggoal_destruct".} =
  Goal_destruct(self)
