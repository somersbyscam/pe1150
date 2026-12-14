import api

proc construct(self: AgentBodyControl, mob: Mob) {.impl: "agentbodycontrol_construct".} =
  construct(BodyControl(self), mob)

proc clientTick(self: AgentBodyControl) {.impl: "agentbodycontrol_clientTick".} =
  self.mob.yBodyRot = self.mob.rot.y

proc destruct(self: AgentBodyControl) {.impl: "agentbodycontrol_destruct".} =
  discard
