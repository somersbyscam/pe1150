import api
import gfxrendertypes

proc construct(self: DefaultUIRendererCompositorStage, client: ClientInstance) {.impl: "defaultuirenderercompositorstage_construct".} =
  construct(MceRenderStage(self))
  self.unk1c = false
  self.client = client

proc preRender(self: DefaultUIRendererCompositorStage, a0: var RenderGraphContext) {.impl: "defaultuirenderercompositorstage_preRender".} =
  if self.unk1c:
    a0.renderContext[].setRenderTarget()
  let settings = MceRendererSettings.instance
  let width = cvttss2siLow32(settings.unk14)
  let height = cvttss2siLow32(settings.unk18)
  a0.renderContext[].setViewport(width, height, 0'f32, 1'f32)
  a0.renderContext[].clearDepthStencilBuffer()

proc postRender(self: DefaultUIRendererCompositorStage, a0: var RenderGraphContext) {.impl: "defaultuirenderercompositorstage_postRender".} = discard

proc destruct(self: DefaultUIRendererCompositorStage) {.impl: "defaultuirenderercompositorstage_destruct".} =
  MceRenderStage_destruct(self)
