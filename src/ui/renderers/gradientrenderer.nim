import api

proc clone(self: GradientRenderer): UICustomRenderer {.impl: "gradientrenderer_clone".} =
  GradientRenderer(gradientDirection: self.gradientDirection, color1: self.color1, color2: self.color2)

proc render(self: GradientRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "gradientrenderer_render".} =
  let renderer = ScreenRenderer.singleton()
  let position = owner.getPosition()
  let size = owner.getSize()
  if int32(self.gradientDirection) == 0:
    renderer[].fillGradient(Vec2(x: position.x, y: position.y), Vec2(x: size.x, y: size.y), self.color1, self.color2)
  else:
    renderer[].fillHorizontalGradient(Vec2(x: position.x, y: position.y), Vec2(x: size.x, y: size.y), self.color1, self.color2)
  let corner = owner.getPosition()
  let extent = owner.getSize()
  renderAabb.x0 = corner.x
  renderAabb.y0 = corner.y
  renderAabb.x1 = corner.x + extent.x
  renderAabb.y1 = corner.y + extent.y

proc setGradientDirection(self: GradientRenderer, direction: GradientRendererGradientDirection) {.impl: "gradientrenderer_setGradientDirection".} = self.gradientDirection = direction

proc setGradientColors(self: GradientRenderer, color1: Color, color2: Color) {.impl: "gradientrenderer_setGradientColors".} =
  self.color1 = color1
  self.color2 = color2

proc destruct(self: GradientRenderer) {.impl: "gradientrenderer_destruct".} = discard
