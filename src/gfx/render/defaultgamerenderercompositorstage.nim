import api
import gfxrendertypes

proc construct(self: DefaultGameRendererCompositorStage, client: ClientInstance) {.impl: "defaultgamerenderercompositorstage_construct".} =
  construct(MceRenderStage(self))
  self.client = client

proc preRender(self: DefaultGameRendererCompositorStage, a0: var RenderGraphContext) {.impl: "defaultgamerenderercompositorstage_preRender".} =
  MceRenderStageWithDefaultBackBuffer_preRender(self, a0)
  let settings = MceRendererSettings.instance
  let width = cvttss2siLow32(settings.unk14)
  let height = cvttss2siLow32(settings.unk18)
  a0.renderContext[].setViewport(width, height, 0'f32, 1'f32)
  GameRenderer.clearRenderTarget(a0, self.client)

proc postRender(self: DefaultGameRendererCompositorStage, a0: var RenderGraphContext) {.impl: "defaultgamerenderercompositorstage_postRender".} =
  MceRenderStageWithDefaultBackBuffer_postRender(self, a0)

proc destruct(self: DefaultGameRendererCompositorStage) {.impl: "defaultgamerenderercompositorstage_destruct".} =
  MceRenderStage_destruct(self)
