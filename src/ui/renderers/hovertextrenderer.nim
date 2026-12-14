import api
import game/components/componentstypes
import gfx/models/gfxmodelstypes
import ui/components/controlhelpers

proc construct(self: HoverTextRenderer) {.impl: "hovertextrenderer_construct".} =
  self.text = ""
  self.unk8 = GlmVec2(x: 0.0'f32, y: 0.0'f32)
  self.offset = HoverTextRenderer.DEFAULT_OFFSET
  self.unk18 = GlmVec2(x: 0.0'f32, y: 0.0'f32)
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_textured")
  self.ninePatch = nil

proc destruct(self: HoverTextRenderer) {.impl: "hovertextrenderer_destruct".} = discard

proc clone(self: HoverTextRenderer): UICustomRenderer {.impl: "hovertextrenderer_clone".} = newHoverTextRenderer()

proc update(self: HoverTextRenderer, client: ClientInstance, owner: UIControl): bool {.impl: "hovertextrenderer_update".} =
  let bag = owner.getPropertyBag()
  var value = Util.EMPTY_STRING
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let item = bag.bag.json.cget("#hover_text")
    if isString(item):
      value = asString(item, "")
  var x = 0.0'f32
  var y = 0.0'f32
  if client.isARVRClient():
    let renderer = client.getGameRenderer()
    let scaleX = GuiData.getInvGuiScale()
    let scaleY = GuiData.getInvGuiScale()
    x = scaleX * float32(renderer.pointerX)
    y = float32(renderer.pointerY) * scaleY
  elif client.useController():
    let selected = client.getScreen().getFocusedControl()
    if selected != nil:
      let first = selected.getPosition().x
      let second = selected.getPosition()
      x = first + HoverTextRenderer.GAMEPAD_OFFSET.x
      y = HoverTextRenderer.GAMEPAD_OFFSET.y + second.y
  elif client.useTouchscreen():
    let position = owner.getPosition()
    x = HoverTextRenderer.GAMEPAD_OFFSET.x + position.x
    y = HoverTextRenderer.GAMEPAD_OFFSET.y + position.y
  else:
    let mouseX = Mouse.getX()
    let scaleX = GuiData.getInvGuiScale()
    let mouseY = Mouse.getY()
    let scaleY = GuiData.getInvGuiScale()
    x = scaleX * float32(mouseX)
    y = float32(mouseY) * scaleY

  if self.text == Util.EMPTY_STRING and self.text == value and feq(x, self.unk8.x) and feq(y, self.unk8.y):
    return false
  self.text = value
  self.unk8 = GlmVec2(x: x, y: y)
  self.buildTextbox(client)
  true

proc buildTextbox(self: HoverTextRenderer, client: ClientInstance) {.impl: "hovertextrenderer_buildTextbox".} =
  let font = client.getFont()
  let lineWidth = font.getLineLength(self.text, 1.0'f32, false)
  let textHeight = font.getTextHeight(self.text, 1.0'f32)
  if client.useController() or client.useTouchscreen():
    self.offset = HoverTextRenderer.GAMEPAD_OFFSET
  else:
    self.offset = HoverTextRenderer.DEFAULT_OFFSET
  let width = float32(lineWidth) + 7.0'f32
  let height = float32(textHeight) + 7.0'f32
  let margin = if client.useController(): 60.0'f32 else: 0.0'f32
  let right = self.unk8.x + width + self.offset.x
  let bottom = self.unk8.y + height + self.offset.y
  let uiWidth = client.getUIWidth()
  let uiHeight = client.getUIHeight()
  let scale = GuiData.getInvGuiScale()
  let overRight = right - float32(uiWidth) * scale
  let overBottom = (margin - float32(uiHeight)) * scale + bottom
  if overBottom > 0.0'f32:
    self.offset.y = self.offset.y - overBottom
  if overRight > 0.0'f32:
    self.offset.x = -(self.offset.x + width)
  if not (self.offset.x + self.unk8.x >= 0.0'f32):
    self.offset.x = -0.5'f32 * width
    self.offset.y = -height

  if (width < self.unk18.x or width > self.unk18.x) or (height < self.unk18.y or height > self.unk18.y):
    let factory = initNinePatchFactory(client.getTextures(),
      ResourceLocation(path: "textures/gui/purpleBorder", fileSystem: ResourceFileSystem(0), unk8: ""))
    let border = IntRectangle(x: 0, y: 0, width: 16, height: 16)
    self.ninePatch = factory.createSymmetrical(border, 3, 3, width, height)
    self.unk18 = GlmVec2(x: width, y: height)

proc render(self: HoverTextRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hovertextrenderer_render".} =
  if self.text.len == 0 or self.ninePatch == nil:
    return
  var x = self.offset.x + self.unk8.x
  var y = self.offset.y + self.unk8.y
  self.ninePatch.draw(tessInstance(), x, y)
  renderAabb.set(x, y, self.unk18.x + x, self.unk18.y + y)
  x = x + 3.5'f32
  y = y + 3.5'f32
  client.getFont().draw(self.text, x, y, Color.WHITE, false, nil, -1'i32)
