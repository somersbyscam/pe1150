import api

proc construct(self: var AgentRenderData) {.impl: "agentrenderdata_construct".} =
  self.hover = 0'f32
  self.lastTimeMs = getTimeMs()
