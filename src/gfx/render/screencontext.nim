import api

proc construct(self: var ScreenContext, context: var RenderGraphContext, a1: uint16) {.impl: "screencontext_construct".} =
  self.uiScreenContext = context.uiScreenContext
  self.renderContext = context.renderContext
  self.camera = context.camera
  self.clock = context.clock
  self.globalConstantBuffers = context.globalConstantBuffers
  self.globalConstantBufferManager = context.globalConstantBufferManager
  self.unk24 = a1
