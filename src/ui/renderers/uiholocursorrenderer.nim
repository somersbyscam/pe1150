import api

proc clone(self: UIHoloCursorRenderer): UICustomRenderer {.impl: "uiholocursorrenderer_clone".} = UIHoloCursorRenderer()

proc render(self: UIHoloCursorRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "uiholocursorrenderer_render".} =
  if client.isHoloCursorNeeded():
    if client.getGameRenderer().unk274:
      if client.getHolosceneRenderer() != nil:
        client.getHolosceneRenderer().renderHoloUICursor(true)

proc destruct(self: UIHoloCursorRenderer) {.impl: "uiholocursorrenderer_destruct".} = discard
