import api
import game/components/componentstypes
import ui/components/controlhelpers

proc construct(self: NameTagRenderer) {.impl: "nametagrenderer_construct".} = self.propertyName = "#playername"

proc clone(self: NameTagRenderer): UICustomRenderer {.impl: "nametagrenderer_clone".} = newNameTagRenderer()

proc render(self: NameTagRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "nametagrenderer_render".} =
  let bag = owner.getPropertyBag()
  var value = ""
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let item = bag.bag.json.cget("#playername")
    if isString(item):
      value = asString(item, "")
  self.propertyName = I18n.get(value)
  let position = owner.getPosition()
  let size = owner.getSize()
  let centerX = size.x * 0.5'f32 + position.x
  let centerY = 0.5'f32 * size.y + position.y
  var halfWidth = 0.0'f32
  if self.propertyName.len != 0:
    halfWidth = float32(client.getFont().getLineLength(self.propertyName, 1.0'f32, false)) * 0.5'f32
  let textHeight = float32(client.getFont().getTextHeight(self.propertyName, 1.0'f32))
  var area = initRectangleArea()
  area.x0 = centerX + -1.0'f32 - halfWidth
  area.y0 = -1.0'f32 + centerY - textHeight * 0.5'f32
  area.x1 = halfWidth + centerX
  area.y1 = textHeight * 0.5'f32 + centerY
  ScreenRenderer.singleton()[].fill(area.x0, area.y0, area.x1, area.y1, Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: 0.25'f32))
  renderAabb = area
  let x = area.x0 + 1.0'f32
  let y = 1.0'f32 + area.y0
  client.getFont().draw(self.propertyName, x, y, Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 1.0'f32), false, nil, -1'i32)

proc destruct(self: NameTagRenderer) {.impl: "nametagrenderer_destruct".} = discard
