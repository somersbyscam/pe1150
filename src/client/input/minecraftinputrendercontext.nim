import api

proc construct(self: MinecraftInputRenderContext, client: ClientInstance) {.impl: "minecraftinputrendercontext_construct".} =
  self.guiComponent = newGuiComponent()
  self.color = Color()
  self.font = client.getFont()
  self.texts = @[]
  self.client = client
  Tessellator.instance.begin(0'i32)

proc destruct(self: MinecraftInputRenderContext) {.impl: "minecraftinputrendercontext_destruct".} =
  ShaderColor.currentShaderColor.setColor(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: GuiData.BUTTONS_TRANSPARENCY))
  let texture = self.client.getTextures().getTexture(ResourceLocation(path: "textures/gui/gui",
    fileSystem: ResourceFileSystem(0), unk8: ""), false)
  Tessellator.instance.draw(ScreenRenderer.mScreenMaterials[3], texture)
  self.RenderText()
  self.texts = @[]
  GuiComponent_destruct(self.guiComponent)
  InputRenderContext_destruct(self)

proc setColor(self: MinecraftInputRenderContext, color: Color) {.impl: "minecraftinputrendercontext_setColor".} =
  self.color = color
  Tessellator.instance.color(color)

proc drawRect(self: MinecraftInputRenderContext, area: RectangleArea, a1: int32, a2: int32, a3: int32, a4: int32) {.impl: "minecraftinputrendercontext_drawRect".} =
  AbstractScreen.drawRectangleArea(Tessellator.instance, area, a1, a2, float32(a3), float32(a4))

proc measureText(self: MinecraftInputRenderContext, position: Vec2, text: string): RectangleArea {.impl: "minecraftinputrendercontext_measureText".} =
  var width = 0'f32
  if text.len != 0:
    width = float32(max(40'i32, self.font.getLineLength(text, 1'f32, false)))
  let scale = GuiData.getGuiScale()
  let full = GuiData.getGuiScale() * 10'f32 + width * scale
  result.x0 = -0.5'f32 * full + position.x
  result.x1 = result.x0 + full
  result.y0 = position.y - GuiData.getGuiScale() * 10'f32
  result.y1 = 10'f32 * GuiData.getGuiScale() + position.y

proc drawText(self: MinecraftInputRenderContext, area: RectangleArea, text: string) {.impl: "minecraftinputrendercontext_drawText".} =
  self.texts.add MinecraftInputRenderContextText(area: area, color: self.color, text: text)

proc RenderText(self: MinecraftInputRenderContext) {.impl: "minecraftinputrendercontext_RenderText".} =
  for item in self.texts:
    let width = self.font.getLineLength(item.text, 1'f32, false)
    let height = self.font.getTextHeight(item.text, 1'f32)
    let x = GuiData.getInvGuiScale() * item.area.centerX() - float32(width) * 0.5'f32
    let y = GuiData.getInvGuiScale() * item.area.centerY() - float32(height) * 0.5'f32
    self.font.draw(item.text, x, y, item.color, false, nil, -1'i32)
