import api

proc clone(self: DebugScreenRenderer): UICustomRenderer {.impl: "debugscreenrenderer_clone".} = DebugScreenRenderer()

proc render(self: DebugScreenRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "debugscreenrenderer_render".} =
  client.getGameRenderer().renderDebugScreen(renderAabb)

proc destruct(self: DebugScreenRenderer) {.impl: "debugscreenrenderer_destruct".} = discard
