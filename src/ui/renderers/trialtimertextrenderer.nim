import api

proc construct(self: TrialTimerTextRenderer) {.impl: "trialtimertextrenderer_construct".} = self.text = ""

proc destruct(self: TrialTimerTextRenderer) {.impl: "trialtimertextrenderer_destruct".} = discard

proc clone(self: TrialTimerTextRenderer): UICustomRenderer {.impl: "trialtimertextrenderer_clone".} =
  TrialTimerTextRenderer(text: Util.EMPTY_STRING)

proc render(self: TrialTimerTextRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "trialtimertextrenderer_render".} =
  discard
