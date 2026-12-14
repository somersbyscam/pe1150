import api

proc construct(self: var UIScreenContext, renderContext: UIRenderContext, a1: int32, a2: int32, a3: float32) {.impl: "uiscreencontext_construct".} =
  self.renderContext = renderContext
  self.unk4 = a1
  self.unk8 = a2
  self.unkc = a3
