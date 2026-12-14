import api
import game/components/componentstypes
import gfx/models/gfxmodelstypes

proc construct(self: HudVignetteRenderer) {.impl: "hudvignetterenderer_construct".} =
  self.intensity = 0.0'f32
  construct(self.mesh)

proc destruct(self: HudVignetteRenderer) {.impl: "hudvignetterenderer_destruct".} = discard

proc clone(self: HudVignetteRenderer): UICustomRenderer {.impl: "hudvignetterenderer_clone".} = newHudVignetteRenderer()

proc renderVignette(self: HudVignetteRenderer, client: ClientInstance, a1: float32, a2: int32, a3: int32): bool {.impl: "hudvignetterenderer_renderVignette".} =
  let strength = a1 * 0.9'f32
  let guiData = client.getGuiData()
  if not (float64(strength) > 0.02):
    return false
  if not guiData.getVignette().isValid() or abs(self.intensity - strength) > 0.02'f32:
    const low = cast[float32](0x3e4ccccc'u32)
    const edge = cast[float32](0x3dcccccc'u32)
    const high = cast[float32](0x3f4ccccd'u32)
    const far = cast[float32](0x3f666666'u32)
    let tessellator = tessInstance()
    tessellator.begin(McePrimitiveMode(2), 12'i32)
    tessellator.color(Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: strength))
    tessellator.vertex(0.0'f32, 0.0'f32, 0.0'f32)
    tessellator.vertex(0.0'f32, 1.0'f32, 0.0'f32)
    tessellator.vertex(1.0'f32, 1.0'f32, 0.0'f32)
    tessellator.vertex(1.0'f32, 0.0'f32, 0.0'f32)
    tessellator.color(Color.NIL)
    tessellator.vertex(low, low, 0.0'f32)
    tessellator.vertex(edge, 0.5'f32, 0.0'f32)
    tessellator.vertex(low, high, 0.0'f32)
    tessellator.vertex(0.5'f32, far, 0.0'f32)
    tessellator.vertex(high, high, 0.0'f32)
    tessellator.vertex(far, 0.5'f32, 0.0'f32)
    tessellator.vertex(high, low, 0.0'f32)
    tessellator.vertex(0.5'f32, edge, 0.0'f32)
    tessellator.beginIndices(0'i32)
    tessellator.triangle(0'u32, 5'u32, 4'u32)
    tessellator.triangle(0'u32, 1'u32, 5'u32)
    tessellator.triangle(5'u32, 1'u32, 6'u32)
    tessellator.triangle(6'u32, 1'u32, 7'u32)
    tessellator.triangle(7'u32, 1'u32, 2'u32)
    tessellator.triangle(8'u32, 7'u32, 2'u32)
    tessellator.triangle(9'u32, 8'u32, 2'u32)
    tessellator.triangle(3'u32, 9'u32, 2'u32)
    tessellator.triangle(3'u32, 10'u32, 9'u32)
    tessellator.triangle(3'u32, 11'u32, 10'u32)
    tessellator.triangle(0'u32, 11'u32, 3'u32)
    tessellator.triangle(0'u32, 4'u32, 11'u32)
    var built = tessellator.`end`(nil, false)
    guiData.getVignette().assign(built)
    destruct(built)
    self.intensity = strength
  var matrixRef = worldStack().push()
  block:
    let matrix = matrixRef.deref()
    for i in 0 .. 3:
      matrix.m[i] = matrix.m[i] * float32(a2)
    for i in 4 .. 7:
      matrix.m[i] = float32(a3) * matrix.m[i]
  guiData.getVignette().render(ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(2)), 0'u32, 0'u32)
  destruct(matrixRef)
  true

proc render(self: HudVignetteRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudvignetterenderer_render".} =
  let width = client.getGuiData().getScreenWidth()
  let height = client.getGuiData().getScreenHeight()
  if not client.getOptions().getFancyGraphics() or client.isARVRClient():
    return
  let depth = client.getCameraTargetEntity().pos.y * cast[float32](0x3c888889'u32)
  var floor = if 0.0'f32 > depth: 0.0'f32 else: depth
  floor = floor * 0.7'f32
  if 1.0'f32 < depth:
    floor = 0.7'f32
  var target = floor + client.getLevelRenderer().getLevelRendererPlayer().getAmbientBrightness()
  if not (target < 1.0'f32):
    target = 1.0'f32
  HudVignetteRenderer.smoothedBrightness = (target - HudVignetteRenderer.smoothedBrightness) * 0.95'f32 + HudVignetteRenderer.smoothedBrightness
  let bag = owner.getPropertyBag()
  var opacity = HudVignetteRenderer.smoothedBrightness
  if bag.bag.has("opacity_override"):
    opacity = 0.0'f32
    if not isNull(bag.bag.json) and isObject(bag.bag.json):
      let item = bag.bag.json.cget("opacity_override")
      if isNumeric(item):
        opacity = asFloat(item, 0.0'f32)
  if self.renderVignette(client, 1.0'f32 - opacity, width, height):
    renderAabb = owner.getAABB()
