import api
import uirendererstypes
import gfx/render/gfxrendertypes

proc construct(self: ProgressBarRenderer) {.impl: "progressbarrenderer_construct".} =
  self.primaryColor = Color(r: 0.0'f32, g: 1.0'f32, b: 0.0'f32, a: 1.0'f32)
  self.secondaryColor = Color(r: 0.3'f32, g: 0.3'f32, b: 0.3'f32, a: 1.0'f32)

proc destruct(self: ProgressBarRenderer) {.impl: "progressbarrenderer_destruct".} = discard

proc clone(self: ProgressBarRenderer): UICustomRenderer {.impl: "progressbarrenderer_clone".} = newProgressBarRenderer()

proc render(self: ProgressBarRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "progressbarrenderer_render".} =
  let bag = owner.getPropertyBag()
  if not bagBool(bag, "#progress_bar_visible"):
    return
  let total = bagFloat(bag, "#progress_bar_total_amount")
  let current = bagFloat(bag, "#progress_bar_current_amount")
  let durability = bagBool(bag, "is_durability")
  let roundValue = bagBool(bag, "round_value")
  var primary = self.primaryColor
  var secondary = self.secondaryColor
  let x = owner.getPosition().x
  let y = owner.getPosition().y
  var width = owner.getSize().x
  var height = owner.getSize().y
  if durability:
    width = width + 1'f32
    height = height + 1'f32
  let ratio = current / total
  let left = GuiData.floorAlignToScreenPixel(x)
  var fillRight = GuiData.floorAlignToScreenPixel(width * ratio + x)
  var right = GuiData.floorAlignToScreenPixel(width + x)
  let top = GuiData.floorAlignToScreenPixel(y)
  var bottom = GuiData.floorAlignToScreenPixel(height + y)
  if roundValue:
    fillRight = float32(cvttss2si32(width * ratio)) + x
  if durability:
    if right - fillRight < 1'f32:
      fillRight = right
    let remaining = 1'f32 - ratio
    primary = Color(r: remaining, g: ratio, b: 0'f32, a: 1'f32)
    secondary = Color(r: remaining * 0.25'f32, g: 0.25'f32, b: 0'f32, a: 1'f32)
    ScreenRenderer.singleton()[].fill(left, top, right, bottom, ProgressBarRenderer.durabilityBackground)
    bottom = bottom + -1'f32
    right = right + -1'f32
  ScreenRenderer.singleton()[].fill(left, top, right, bottom, secondary)
  ScreenRenderer.singleton()[].fill(left, top, fillRight, bottom, primary)
  renderAabb = initRectangleArea(left, top, right, bottom, true)

proc setPrimaryColor(self: ProgressBarRenderer, color: Color) {.impl: "progressbarrenderer_setPrimaryColor".} = self.primaryColor = color

proc setSecondaryColor(self: ProgressBarRenderer, color: Color) {.impl: "progressbarrenderer_setSecondaryColor".} = self.secondaryColor = color
