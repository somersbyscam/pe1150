import gfxentitytypes
import ../models/gfxmodelstypes
import api

const screenMaterialNames: array[7, string] = [
  "ui_textured", "ui_fill_color", "ui_fill_gradient", "ui_texture_and_color",
  "ui_texture_and_color_blur", "ui_textured_and_glcolor", "ui_fill_stencil"]
const texel = 0.00390625'f32
const texelBias = 1.1920928955078125e-07'f32

proc unitClamp(value: float32): float32 {.inline.} =
  if 1'f32 < value: 1'f32 else: maxss(value, 0'f32)

proc unitClampNan(value: float32): float32 {.inline.} =
  if 1'f32 < value: 1'f32 else: maxss(0'f32, value)

proc solidQuad(x0, y0, x1, y1: float32, color: Color) =
  ShaderColor.currentShaderColor.setColor(color)
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  tessellator.vertex(x0, y1, 0'f32)
  tessellator.vertex(x1, y1, 0'f32)
  tessellator.vertex(x1, y0, 0'f32)
  tessellator.vertex(x0, y0, 0'f32)
  tessellator.draw(ScreenRenderer.mScreenMaterials[1])

proc gradientQuad(x0, y0, x1, y1: float32, first, second: Color) =
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  tessellator.color(first)
  tessellator.vertex(x1, y0, 0'f32)
  tessellator.vertex(x0, y0, 0'f32)
  tessellator.color(second)
  tessellator.vertex(x0, y1, 0'f32)
  tessellator.vertex(x1, y1, 0'f32)
  tessellator.draw(ScreenRenderer.mScreenMaterials[2])

proc sideGradientQuad(x0, y0, x1, y1: float32, first, second: Color) =
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  tessellator.color(second)
  tessellator.vertex(x1, y0, 0'f32)
  tessellator.color(first)
  tessellator.vertex(x0, y0, 0'f32)
  tessellator.vertex(x0, y1, 0'f32)
  tessellator.color(second)
  tessellator.vertex(x1, y1, 0'f32)
  tessellator.draw(ScreenRenderer.mScreenMaterials[2])

proc singleton(T: typedesc[ScreenRenderer]): ptr ScreenRenderer {.impl: "screenrenderer_singleton".} =
  if ScreenRenderer.singletonPtr == nil:
    ScreenRenderer.singletonPtr = create(ScreenRenderer)
  ScreenRenderer.singletonPtr

proc construct(self: var ScreenRenderer) {.impl: "screenrenderer_construct".} =
  discard

proc reloadResources(self: var ScreenRenderer, textures: MceTextureGroup) {.impl: "screenrenderer_reloadResources".} =
  let group = MceRenderMaterialGroup.common
  for i, name in screenMaterialNames:
    var material = newMceMaterialPtr(group, name)
    ScreenRenderer.mScreenMaterials[i].assign(material)
    destruct(material)
  var gui = textures.getTexture(ResourceLocation(path: "textures/gui/gui"), false)
  ScreenRenderer.guiTex.assign(gui)
  destruct(gui)
  var touch = textures.getTexture(ResourceLocation(path: "textures/gui/touchgui"), false)
  ScreenRenderer.touchGuiTex.assign(touch)
  destruct(touch)
  var touch2 = textures.getTexture(ResourceLocation(path: "textures/gui/touchgui2"), false)
  ScreenRenderer.touchGui2Tex.assign(touch2)
  destruct(touch2)
  var sheet = textures.getTexture(ResourceLocation(path: "textures/gui/spritesheet"), false)
  ScreenRenderer.spritesheetTex.assign(sheet)
  destruct(sheet)
  var sheet2 = textures.getTexture(ResourceLocation(path: "textures/gui/spritesheet2"), false)
  ScreenRenderer.spritesheetTex2.assign(sheet2)
  destruct(sheet2)

proc drawCenteredString(self: var ScreenRenderer, a0: Font, a1: string, a2: int32, a3: int32, a4: Color) {.impl: "screenrenderer_drawCenteredString".} =
  let width = a0.getLineLength(a1, 1'f32, false)
  a0.drawShadow(a1, float32(a2 - width div 2'i32), float32(a3), a4, false, nil)

proc drawString(self: var ScreenRenderer, a0: Font, a1: string, a2: int32, a3: int32, a4: Color) {.impl: "screenrenderer_drawString".} =
  a0.drawShadow(a1, float32(a2), float32(a3), a4, false, nil)

proc blit(self: var ScreenRenderer, a0: MceTexturePtr, a1: IntRectangle) {.impl: "screenrenderer_blit".} =
  let x0 = float32(a1.x)
  let x1 = float32(a1.x + a1.width)
  let y0 = float32(a1.y)
  let y1 = float32(a1.y + a1.height)
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  tessellator.vertexUV(x0, y1, 0'f32, 0'f32, 1'f32)
  tessellator.vertexUV(x1, y1, 0'f32, 1'f32, 1'f32)
  tessellator.vertexUV(x1, y0, 0'f32, 1'f32, 0'f32)
  tessellator.vertexUV(x0, y0, 0'f32, 0'f32, 0'f32)
  tessellator.draw(ScreenRenderer.mScreenMaterials[0], a0)

proc blit(self: var ScreenRenderer, a0: MceTexturePtr, a1: int32, a2: int32, a3: int32, a4: int32, a5: int32, a6: int32, a7: int32, a8: int32, a9: ptr MceMaterialPtr) {.impl: "screenrenderer_blitV2".} =
  var uWidth = a7
  var vHeight = a8
  if uWidth == 0:
    uWidth = a5
  if vHeight == 0:
    vHeight = a6
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  let u0 = unitClamp(float32(a3) * texel + texelBias)
  let v1 = unitClamp(float32(vHeight + a4) * texel - texelBias)
  tessellator.vertexUV(float32(a1), float32(a6 + a2), 0'f32, u0, v1)
  let u1 = unitClamp(float32(uWidth + a3) * texel - texelBias)
  tessellator.vertexUV(float32(a5 + a1), float32(a6 + a2), 0'f32, u1, v1)
  let v0 = unitClampNan(float32(a4) * texel + texelBias)
  tessellator.vertexUV(float32(a5 + a1), float32(a2), 0'f32, u1, v0)
  tessellator.vertexUV(float32(a1), float32(a2), 0'f32, u0, v0)
  if a9 == nil:
    tessellator.draw(ScreenRenderer.mScreenMaterials[0], a0)
  else:
    tessellator.draw(a9[], a0)

proc blit(self: var ScreenRenderer, a0: MceTexturePtr, a1: float32, a2: float32, a3: int32, a4: int32, a5: float32, a6: float32, a7: int32, a8: int32, a9: ptr MceMaterialPtr) {.impl: "screenrenderer_blitV3".} =
  var uWidth = ftoi(a5)
  if a7 != 0:
    uWidth = a7
  var vHeight = ftoi(a6)
  if a8 != 0:
    vHeight = a8
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  let u0 = unitClamp(float32(a3) * texel + texelBias)
  let v1 = unitClamp(float32(vHeight + a4) * texel - texelBias)
  tessellator.vertexUV(a1, a6 + a2, 0'f32, u0, v1)
  let u1 = unitClamp(float32(uWidth + a3) * texel - texelBias)
  tessellator.vertexUV(a5 + a1, a6 + a2, 0'f32, u1, v1)
  let v0 = unitClampNan(float32(a4) * texel + texelBias)
  tessellator.vertexUV(a5 + a1, a2, 0'f32, u1, v0)
  tessellator.vertexUV(a1, a2, 0'f32, u0, v0)
  if a9 == nil:
    tessellator.draw(ScreenRenderer.mScreenMaterials[0], a0)
  else:
    tessellator.draw(a9[], a0)

proc blit(self: var ScreenRenderer, a0: MceTexturePtr, a1: seq[BlitParams]) {.impl: "screenrenderer_blitV4".} =
  let tessellator = tessInstance()
  tessellator.begin(int32(a1.len * 4))
  for p in a1:
    var uWidth = p.uWidth
    if uWidth == 0:
      uWidth = p.width
    var vHeight = p.vHeight
    if vHeight == 0:
      vHeight = p.height
    let u0 = unitClamp(float32(p.u) * texel + texelBias)
    let v1 = unitClamp(float32(vHeight + p.v) * texel - texelBias)
    let bottom = float32(p.height + p.y)
    let left = float32(p.x)
    tessellator.vertexUV(left, bottom, 0'f32, u0, v1)
    let right = float32(p.width + p.x)
    let u1 = unitClamp(float32(uWidth + p.u) * texel - texelBias)
    tessellator.vertexUV(right, bottom, 0'f32, u1, v1)
    let top = float32(p.y)
    let v0 = unitClamp(float32(p.v) * texel + texelBias)
    tessellator.vertexUV(right, top, 0'f32, u1, v0)
    tessellator.vertexUV(left, top, 0'f32, u0, v0)
  tessellator.draw(ScreenRenderer.mScreenMaterials[0], a0)

proc fill(self: ScreenRenderer, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color) {.impl: "screenrenderer_fill".} =
  solidQuad(float32(a0), float32(a1), float32(a2), float32(a3), a4)

proc fill(self: ScreenRenderer, a0: float32, a1: float32, a2: float32, a3: float32, a4: Color) {.impl: "screenrenderer_fillV2".} =
  solidQuad(a0, a1, a2, a3, a4)

proc fillStencil(self: ScreenRenderer, a0: float32, a1: float32, a2: float32, a3: float32) {.impl: "screenrenderer_fillStencil".} =
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  tessellator.vertex(a0, a3, 0'f32)
  tessellator.vertex(a2, a3, 0'f32)
  tessellator.vertex(a2, a1, 0'f32)
  tessellator.vertex(a0, a1, 0'f32)
  tessellator.draw(ScreenRenderer.mScreenMaterials[6])

proc fillGradient(self: var ScreenRenderer, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color, a5: Color) {.impl: "screenrenderer_fillGradient".} =
  gradientQuad(float32(a0), float32(a1), float32(a2), float32(a3), a4, a5)

proc fillGradient(self: var ScreenRenderer, a0: float32, a1: float32, a2: float32, a3: float32, a4: Color, a5: Color) {.impl: "screenrenderer_fillGradientV2".} =
  gradientQuad(a0, a1, a2, a3, a4, a5)

proc fillGradient(self: ScreenRenderer, a: Vec2, b: Vec2, top: Color, bottom: Color) {.impl: "screenrenderer_fillGradientV3".} =
  gradientQuad(a.x, a.y, b.x + a.x, b.y + a.y, top, bottom)

proc fillHorizontalGradient(self: var ScreenRenderer, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color, a5: Color) {.impl: "screenrenderer_fillHorizontalGradient".} =
  sideGradientQuad(float32(a0), float32(a1), float32(a2), float32(a3), a4, a5)

proc fillHorizontalGradient(self: var ScreenRenderer, a0: float32, a1: float32, a2: float32, a3: float32, a4: Color, a5: Color) {.impl: "screenrenderer_fillHorizontalGradientV2".} =
  sideGradientQuad(a0, a1, a2, a3, a4, a5)

proc fillHorizontalGradient(self: ScreenRenderer, a: Vec2, b: Vec2, left: Color, right: Color) {.impl: "screenrenderer_fillHorizontalGradientV3".} =
  sideGradientQuad(a.x, a.y, b.x + a.x, b.y + a.y, left, right)

proc drawRect(self: var ScreenRenderer, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color, a5: int32) {.impl: "screenrenderer_drawRect".} =
  let top = float32(a1)
  let left = float32(a0)
  let right = float32(a2)
  let bottom = float32(a3)
  solidQuad(left, top, right, float32(a5 + a1), a4)
  solidQuad(left, float32(a3 - a5), right, bottom, a4)
  solidQuad(left, top, float32(a0 + a5), bottom, a4)
  solidQuad(float32(a2 - a5), top, right, bottom, a4)

proc drawRect(self: var ScreenRenderer, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color, a5: Color, a6: Color, a7: Color, a8: int32) {.impl: "screenrenderer_drawRectV2".} =
  let left = float32(a0)
  let top = float32(a1)
  let bottom = float32(a3)
  let right = float32(a2)
  solidQuad(left, top, float32(a8 + a0), bottom, a6)
  solidQuad(float32(a2 - a8), top, right, bottom, a7)
  solidQuad(left, top, right, float32(a1 + a8), a4)
  solidQuad(left, float32(a3 - a8), right, bottom, a5)

proc blitRaw(self: var ScreenRenderer, a0: MceTexturePtr, a1: float32, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32, a9: float32) {.impl: "screenrenderer_blitRaw".} =
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  tessellator.vertexUV(a1, a3, a5, a7, a9)
  tessellator.vertexUV(a2, a3, a5, a6, a9)
  tessellator.vertexUV(a2, a4, a5, a6, a8)
  tessellator.vertexUV(a1, a4, a5, a7, a8)
  tessellator.draw(ScreenRenderer.mScreenMaterials[5], a0)

proc getMaterial(self: ScreenRenderer, material: ScreenRendererScreenMaterial): MceMaterialPtr {.impl: "screenrenderer_getMaterial".} =
  ScreenRenderer.mScreenMaterials[int(material)]
