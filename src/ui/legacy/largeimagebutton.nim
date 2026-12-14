import api

proc construct(self: LargeImageButton, id: int32, msg: string) {.impl: "largeimagebutton_construct".} =
  construct(ImageButton(self), id, msg)
  self.unkbc = 1.0
  self.width = 0x48
  self.height = 0x48

proc construct(self: LargeImageButton, id: int32, msg: string, imageDef: ImageDef) {.impl: "largeimagebutton_constructV2".} =
  construct(ImageButton(self), id, msg)
  if imageDef.texture != nil:
    self.imageDef.texture.assign(imageDef.texture)
  self.imageDef.x = imageDef.x
  self.imageDef.y = imageDef.y
  self.imageDef.width = imageDef.width
  self.imageDef.height = imageDef.height
  self.imageDef.uv = imageDef.uv
  self.imageDef.unk34 = imageDef.unk34
  LargeImageButton_setupDefault(self)

proc setupDefault(self: LargeImageButton) {.impl: "largeimagebutton_setupDefault".} =
  self.unkbc = 1.0
  self.width = 0x48
  self.height = 0x48

proc render(self: LargeImageButton, game: MinecraftGame, x: int32, y: int32) {.impl: "largeimagebutton_render".} =
  if not self.visible:
    return
  let font = game.getFont()
  ShaderColor.currentShaderColor.setColor(self.imageColor)
  let hovered = self.active and self.pressed and x >= self.x and y >= self.y and x < self.x + self.width and y < self.y + self.height
  self.renderBg(game, x, y)
  if self.imageDef.texture.toBool():
    let tessellator = Tessellator.instance
    tessellator.begin(4'i32)
    tessellator.color(if self.active: -1'i32 else: cast[int32](0xff808080'u32))
    var halfWidth = self.imageDef.width * 0.5'f32
    var halfHeight = 0.5'f32 * self.imageDef.height
    let offsetX = float32(self.imageDef.x) + halfWidth
    let offsetY = float32(self.imageDef.y) + halfHeight
    var scale: float32
    if hovered:
      let shrunk = self.unkbc + -0.025'f32
      scale = if shrunk > 0.95'f32: shrunk else: 0.95'f32
    else:
      let grown = self.unkbc + 0.025'f32
      scale = if not (grown >= 1.0'f32): grown else: 1.0'f32
    self.unkbc = scale
    let centerX = float32(self.x) + offsetX
    let centerY = float32(self.y) + offsetY
    halfWidth = halfWidth * scale
    halfHeight = halfHeight * scale
    var u0 = 0.0'f32
    var v0 = 0.0'f32
    var u1 = 1.0'f32
    var v1 = 1.0'f32
    if self.imageDef.unk34:
      let uv = self.imageDef.uv
      let shiftedU = if hovered: uv.width else: 0'i32
      let texelU = 1.0'f32 / self.imageDef.width
      u0 = float32(shiftedU +% uv.x) * texelU
      u1 = float32((uv.width shl int32(hovered)) +% uv.x) * texelU
      let texelV = 1.0'f32 / self.imageDef.height
      v0 = float32(uv.y) * texelV
      v1 = float32(uv.y +% uv.height) * texelV
    tessellator.vertexUV(centerX - halfWidth, centerY - halfHeight, 0.0'f32, u0, v0)
    tessellator.vertexUV(centerX - halfWidth, halfHeight + centerY, 0.0'f32, u0, v1)
    tessellator.vertexUV(halfWidth + centerX, halfHeight + centerY, 0.0'f32, u1, v1)
    tessellator.vertexUV(halfWidth + centerX, centerY - halfHeight, 0.0'f32, u1, v0)
    tessellator.draw(ScreenRenderer.mScreenMaterials[3], self.imageDef.texture)
  var color: Color
  if not self.active:
    let grey = cast[float32](0x3f20a0a1'u32)
    color = Color(r: grey, g: grey, b: grey, a: 1.0'f32)
  elif not hovered and not self.isSelected():
    let normal = cast[float32](0x3f60e0e2'u32)
    color = Color(r: normal, g: normal, b: normal, a: 1.0'f32)
  else:
    color = Color(r: 1.0'f32, g: 1.0'f32, b: cast[float32](0x3f20a0a1'u32), a: 1.0'f32)
  var renderer = initScreenRenderer()
  renderer.drawCenteredString(font, self.msg, self.width div 2 + self.x, self.y + 0xb, color)

proc destruct(self: LargeImageButton) {.impl: "largeimagebutton_destruct".} =
  ImageButton_destruct(self)
