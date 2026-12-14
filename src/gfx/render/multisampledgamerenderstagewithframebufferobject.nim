import api

proc construct(self: MultisampledGameRenderStageWithFrameBufferObject, client: ClientInstance) {.impl: "multisampledgamerenderstagewithframebufferobject_construct".} =
  construct(MceMultisampledRenderStageWithFrameBufferObject(self))
  self.client = client

proc preRender(self: MultisampledGameRenderStageWithFrameBufferObject, a0: var RenderGraphContext) {.impl: "multisampledgamerenderstagewithframebufferobject_preRender".} =
  self.setupStage(a0, false)
  GameRenderer.clearRenderTarget(a0, self.client)

proc destruct(self: MultisampledGameRenderStageWithFrameBufferObject) {.impl: "multisampledgamerenderstagewithframebufferobject_destruct".} =
  MceMultisampledRenderStageWithFrameBufferObject_destruct(self)
