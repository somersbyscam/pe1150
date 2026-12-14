import api
import aitypes
import gamemath

proc construct(self: AgentLookControl, agent: Agent) {.impl: "agentlookcontrol_construct".} =
  construct(LookControl(self), agent)
  self.yMax = AgentLookControl.sBaseYMax

proc tick(self: AgentLookControl) {.impl: "agentlookcontrol_tick".} =
  let agent = Agent(self.mob)
  var yMax = AgentLookControl.sBaseYMax
  yMax = yMax * agent.getMoveSpeedScalar()
  self.yMax = yMax
  agent.rot.x = 0
  var res: float32
  if not self.hasWanted:
    let h = agent.yHeadRot
    res = clampSym(wrapDegrees(agent.yBodyRot - h), yMax) + h
  else:
    self.hasWanted = false
    let p = agent.getAttachPos(EntityLocation(3))
    let wy = self.wantedPos.y
    let dx = self.wantedPos.x - p.x
    let dz = self.wantedPos.z - p.z
    let a1 = arctan2(float64(dz), float64(dx))
    let k = 1.0'f64 / float64(aiPi)
    let yawT = a1 * 180.0'f64 * k + -90.0'f64
    let a2 = arctan2(float64(wy - p.y), float64(sqrt(dz * dz + dx * dx)))
    let pitch = agent.rot.x
    let dp = wrapDegrees((-pitch) - float32(180.0'f64 * a2 * k))
    agent.rot.x = clampSym(dp, self.xMax) + pitch
    let body = agent.yBodyRot
    let h = agent.yHeadRot
    var d = wrapDegrees(float32(yawT) - body)
    d = minss(d, 85.0'f32)
    d = maxss(d, -85.0'f32)
    let d2 = wrapDegrees((body - h) + d)
    res = clampSym(d2, self.yMax) + h
  agent.yHeadRot = res

proc destruct(self: AgentLookControl) {.impl: "agentlookcontrol_destruct".} =
  discard
