import api

proc copyImageDef(self: ImageButton, imageDef: ImageDef) =
  if imageDef.texture != nil:
    self.imageDef.texture.assign(imageDef.texture)
  self.imageDef.x = imageDef.x
  self.imageDef.y = imageDef.y
  self.imageDef.width = imageDef.width
  self.imageDef.height = imageDef.height
  self.imageDef.uv = imageDef.uv
  self.imageDef.unk34 = imageDef.unk34

proc destruct(self: ImageButton) {.impl: "imagebutton_destruct".} =
  if self.imageDef.texture != nil:
    self.imageDef.texture.destruct()
  Button_destruct(self)

proc construct(self: ImageButton, id: int32, msg: string) {.impl: "imagebutton_construct".} =
  construct(Button(self), id, msg, false)
  self.imageDef.texture = newMceTexturePtr()
  self.imageDef.x = 0
  self.imageDef.y = 0
  self.imageDef.width = 16.0
  self.imageDef.height = 16.0
  self.imageDef.uv = IntRectangle(x: 0, y: 0, width: 1, height: 1)
  self.imageDef.unk34 = false
  self.imageColor = Color.WHITE
  self.yOffset = 0x10
  ImageButton_setupDefault(self)

proc construct(self: ImageButton, id: int32, msg: string, imageDef: ImageDef) {.impl: "imagebutton_constructV2".} =
  construct(Button(self), id, msg, false)
  self.imageDef.texture = newMceTexturePtr()
  self.copyImageDef(imageDef)
  self.imageColor = Color.WHITE
  self.yOffset = 0x10
  ImageButton_setupDefault(self)

proc setupDefault(self: ImageButton) {.impl: "imagebutton_setupDefault".} =
  self.width = 0x30
  self.height = 0x30
  self.unkb4 = true

proc setImageDef(self: ImageButton, imageDef: ImageDef, resize: bool) {.impl: "imagebutton_setImageDef".} =
  self.copyImageDef(imageDef)
  if resize:
    self.width = ftoi(imageDef.width)
    self.height = ftoi(imageDef.height)

proc render(self: ImageButton, game: MinecraftGame, x: int32, y: int32) {.impl: "imagebutton_render".} =
  if not self.visible:
    return
  let font = game.getFont()
  self.renderBg(game, x, y)
  if self.isSelected():
    self.drawSelected(1)
  let hovered = self.active and self.pressed and x >= self.x and y >= self.y and x < self.x + self.width and y < self.y + self.height
  let second = self.isSecondImage(hovered)
  var tint = self.imageColor
  ShaderColor.currentShaderColor.setColor(tint)
  if not self.active:
    tint.r = tint.r * 0.5'f32
    tint.g = tint.g * 0.5'f32
    tint.b = 0.5'f32 * tint.b
    tint.a = 0.75'f32
    ShaderColor.currentShaderColor.setColor(tint)
  if self.imageDef.texture.toBool():
    let tessellator = Tessellator.instance
    tessellator.begin(4'i32)
    tessellator.color(if self.active: -1'i32 else: cast[int32](0xff808080'u32))
    var halfWidth = float32(self.width) / self.imageDef.width * 0.5'f32 * self.imageDef.width
    var halfHeight = float32(self.height) / self.imageDef.height * 0.5'f32 * self.imageDef.height
    let offsetX = float32(self.imageDef.x) + halfWidth
    let offsetY = float32(self.imageDef.y) + halfHeight
    if self.unkb4 and hovered:
      halfWidth = halfWidth * 0.95'f32
      halfHeight = halfHeight * 0.95'f32
    let centerX = float32(self.x) + offsetX
    let centerY = float32(self.y) + offsetY
    var u0 = 0.0'f32
    var v0 = 0.0'f32
    var u1 = 1.0'f32
    var v1 = 1.0'f32
    if self.imageDef.unk34:
      let uv = self.imageDef.uv
      let shiftedU = if second: uv.width else: 0'i32
      u0 = float32(shiftedU +% uv.x) / float32(float64(self.imageDef.texture.get()[].getDescription().width))
      u1 = float32((uv.width shl int32(second)) +% uv.x) / float32(float64(self.imageDef.texture.get()[].getDescription().width))
      v0 = float32(uv.y) / float32(float64(self.imageDef.texture.get()[].getDescription().height))
      v1 = float32(uv.height +% uv.y) / float32(float64(self.imageDef.texture.get()[].getDescription().height))
    tessellator.vertexUV(centerX - halfWidth, centerY - halfHeight, 0.0'f32, u0, v0)
    tessellator.vertexUV(centerX - halfWidth, halfHeight + centerY, 0.0'f32, u0, v1)
    tessellator.vertexUV(halfWidth + centerX, halfHeight + centerY, 0.0'f32, u1, v1)
    tessellator.vertexUV(halfWidth + centerX, centerY - halfHeight, 0.0'f32, u1, v0)
    tessellator.draw(ScreenRenderer.mScreenMaterials[5], self.imageDef.texture)
  if self.msg.len != 0:
    var textY = self.yOffset + self.y
    var color: Color
    if not self.active:
      let grey = cast[float32](0x3f20a0a1'u32)
      color = Color(r: grey, g: grey, b: grey, a: 1.0'f32)
    elif not hovered:
      let normal = cast[float32](0x3f60e0e2'u32)
      color = Color(r: normal, g: normal, b: normal, a: 1.0'f32)
    else:
      textY += 1
      color = Color(r: 1.0'f32, g: 1.0'f32, b: cast[float32](0x3f20a0a1'u32), a: 1.0'f32)
    var renderer = initScreenRenderer()
    renderer.drawCenteredString(font, self.msg, self.width div 2 + self.x, textY, color)

proc setYOffset(self: ImageButton, offset: int32) {.impl: "imagebutton_setYOffset".} =
  self.yOffset = offset

proc renderBg(self: ImageButton, game: MinecraftGame, x: int32, y: int32) {.impl: "imagebutton_renderBg".} =
  discard

proc isSecondImage(self: ImageButton, hovered: bool): bool {.impl: "imagebutton_isSecondImage".} =
  hovered
