import api

proc construct(self: AgentCommandExecutionGoal, mob: Mob) {.impl: "agentcommandexecutiongoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(2)

proc canUse(self: AgentCommandExecutionGoal): bool {.impl: "agentcommandexecutiongoal_canUse".} =
  let c = self.mob.getAgentCommandComponent()
  if c.isNil:
    return false
  c.hasCommand()

proc start(self: AgentCommandExecutionGoal) {.impl: "agentcommandexecutiongoal_start".} =
  if self.mob.getEntityTypeId() == 0x138:
    Agent(self.mob).startCommandMode()

proc stop(self: AgentCommandExecutionGoal) {.impl: "agentcommandexecutiongoal_stop".} =
  if self.mob.getEntityTypeId() == 0x138:
    Agent(self.mob).stopCommandMode()

proc canInterrupt(self: AgentCommandExecutionGoal): bool {.impl: "agentcommandexecutiongoal_canInterrupt".} =
  false

proc appendDebugInfo(self: AgentCommandExecutionGoal, info: var string) {.impl: "agentcommandexecutiongoal_appendDebugInfo".} =
  info.add "AgentCommandExecution"

proc destruct(self: AgentCommandExecutionGoal) {.impl: "agentcommandexecutiongoal_destruct".} =
  Goal_destruct(self)
