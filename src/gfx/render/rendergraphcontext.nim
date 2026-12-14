import api

proc construct(self: var RenderGraphContext, renderContext: var MceRenderContext, camera: var MceCamera, clock: var MceClock, globalConstantBuffers: var MceGlobalConstantBuffers, globalConstantBufferManager: var MceGlobalConstantBufferManager, uiRenderContext: var UIRenderContext, a6: int32, a7: int32, a8: float32) {.impl: "rendergraphcontext_construct".} =
  construct(self.uiScreenContext, uiRenderContext, a6, a7, a8)
  self.renderContext = addr renderContext
  self.camera = addr camera
  self.clock = addr clock
  self.globalConstantBuffers = addr globalConstantBuffers
  self.globalConstantBufferManager = addr globalConstantBufferManager
