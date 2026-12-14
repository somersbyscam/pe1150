import api

proc construct(self: ImageWithBackground, id: int32) {.impl: "imagewithbackground_construct".} =
  construct(LargeImageButton(self), id, "")
  self.backgroundLayer1 = nil
  self.backgroundLayer2 = nil

proc destruct(self: ImageWithBackground) {.impl: "imagewithbackground_destruct".} =
  self.backgroundLayer2 = nil
  self.backgroundLayer1 = nil
  ImageButton_destruct(self)

proc init(self: ImageWithBackground, textures: MceTextureGroup, width: int32, height: int32, rect1: IntRectangle, rect2: IntRectangle, a5: int32, a6: int32, texture: ResourceLocation) {.impl: "imagewithbackground_init".} =
  let factory = initNinePatchFactory(textures, texture)
  self.backgroundLayer1 = factory.createSymmetrical(rect1, a5, a6, float32(width), float32(height))
  self.backgroundLayer2 = factory.createSymmetrical(rect2, a5, a6, float32(width), float32(height))

proc setSize(self: ImageWithBackground, width: float32, height: float32) {.impl: "imagewithbackground_setSize".} =
  self.width = ftoi(width)
  self.height = ftoi(height)
  if self.backgroundLayer1 != nil and self.backgroundLayer2 != nil:
    self.backgroundLayer1.setSize(width, height)
    self.backgroundLayer2.setSize(width, height)

proc renderBg(self: ImageWithBackground, game: MinecraftGame, x: int32, y: int32) {.impl: "imagewithbackground_renderBg".} =
  self.backgroundLayer1.setSize(float32(self.width), float32(self.height))
  self.backgroundLayer2.setSize(float32(self.width), float32(self.height))
  if self.backgroundLayer1 != nil and self.backgroundLayer2 != nil:
    var layer = self.backgroundLayer2
    let hovered = self.active and self.pressed and x >= self.x and y >= self.y and self.width + self.x > x and self.height + self.y > y
    if not hovered:
      layer = if self.isSelected(): self.backgroundLayer2 else: self.backgroundLayer1
    layer.draw(Tessellator.instance, float32(self.x), float32(self.y))

proc render(self: ImageWithBackground, game: MinecraftGame, x: int32, y: int32) {.impl: "imagewithbackground_render".} =
  if not self.visible:
    return
  let font = game.getFont()
  ShaderColor.currentShaderColor.setColor(Color.WHITE)
  let hovered = self.active and self.pressed and self.x <= x and self.y <= y and self.x + self.width > x and
    self.y + self.height > y
  if self.isSelected():
    self.drawSelected(1)
  self.renderBg(game, x, y)
  if self.imageDef.texture.toBool():
    let tessellator = Tessellator.instance
    tessellator.begin(4'i32)
    tessellator.color(if self.active: -1'i32 else: cast[int32](0xff808080'u32))
    let imageWidth = self.imageDef.width
    let imageHeight = self.imageDef.height
    var halfHeight = imageHeight * 0.5'f32
    var halfWidth = imageWidth * 0.5'f32
    let offsetX = (float32(self.imageDef.x) + halfWidth) + (float32(self.width) - imageWidth) * 0.5'f32
    let offsetY = (float32(self.imageDef.y) + halfHeight) + (float32(self.height) - imageHeight) * 0.5'f32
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
      let inset = cast[float32](0x3a83126f'u32)
      let outset = cast[float32](0xba83126f'u32)
      u0 = float32(uv.x) / float32(float64(self.imageDef.texture.deref2()[].getDescription().width)) + inset
      u1 = float32(uv.width +% uv.x) / float32(float64(self.imageDef.texture.deref2()[].getDescription().width)) + outset
      v0 = float32(uv.y) / float32(float64(self.imageDef.texture.deref2()[].getDescription().height)) + inset
      v1 = float32(uv.height +% uv.y) / float32(float64(self.imageDef.texture.deref2()[].getDescription().height)) + outset
    let left = centerX - halfWidth
    let top = centerY - halfHeight
    tessellator.vertexUV(left, top, 0.0'f32, u0, v0)
    let bottom = halfHeight + centerY
    tessellator.vertexUV(left, bottom, 0.0'f32, u0, v1)
    let right = halfWidth + centerX
    tessellator.vertexUV(right, bottom, 0.0'f32, u1, v1)
    tessellator.vertexUV(right, top, 0.0'f32, u1, v0)
    tessellator.draw(ScreenRenderer.mScreenMaterials[3], self.imageDef.texture)
  var color: Color
  if not self.active:
    let grey = cast[float32](0x3f20a0a1'u32)
    color = Color(r: grey, g: grey, b: grey, a: 1.0'f32)
  elif hovered or self.isSelected():
    color = Color(r: 1.0'f32, g: 1.0'f32, b: cast[float32](0x3f20a0a1'u32), a: 1.0'f32)
  else:
    let normal = cast[float32](0x3f60e0e2'u32)
    color = Color(r: normal, g: normal, b: normal, a: 1.0'f32)
  var renderer = initScreenRenderer()
  renderer.drawCenteredString(font, self.msg, self.width div 2 + self.x, self.y + 0xb, color)
