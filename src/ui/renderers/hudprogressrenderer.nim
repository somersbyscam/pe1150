import api
import gfx/models/gfxmodelstypes

proc construct(self: HudProgressRenderer) {.impl: "hudprogressrenderer_construct".} =
  self.alpha = 0.0'f32
  construct(self.mesh)
  construct(self.mesh2)

proc destruct(self: HudProgressRenderer) {.impl: "hudprogressrenderer_destruct".} = discard

proc clone(self: HudProgressRenderer): UICustomRenderer {.impl: "hudprogressrenderer_clone".} = newHudProgressRenderer()

proc render(self: HudProgressRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudprogressrenderer_render".} =
  discard client.getGuiData().getScreenWidth()
  discard client.getGuiData().getScreenHeight()
  if self.renderProgressIndicator(client, 0'i32, 0'i32, 1.0'f32):
    renderAabb = owner.getAABB()

proc renderProgressIndicator(self: HudProgressRenderer, client: ClientInstance, a1: int32, a2: int32, a3: float32): bool {.impl: "hudprogressrenderer_renderProgressIndicator".} =
  if client.getOptions().getHideGui():
    return false
  let selected = client.getLocalPlayer().getSelectedItem()[].item
  let bow = Item.mBow
  let inUse = client.getLocalPlayer().getItemInUse()[].item
  let guiData = client.getGuiData()
  if not client.getInput().useFreeformPickDirection():
    return false
  if selected == bow and selected == inUse:
    return false
  var matrixRef = worldStack().push()
  discard client.getGuiData()
  let scale = GuiData.getInvGuiScale()
  let pointerX = cast[int16](guiData.getPointerX())
  let pointerY = cast[int16](guiData.getPointerY())
  block:
    let matrix = matrixRef.deref()
    let x = float32(pointerX) * scale
    let y = float32(pointerY) * scale
    for i in 0 .. 3:
      matrix.m[12 + i] = x * matrix.m[i] + matrix.m[12 + i] + y * matrix.m[4 + i]
  matScale(matrixRef.deref()[], scale * 3.5'f32)
  if guiData.getShowProgress():
    self.alpha = GuiData.calcNewAlpha(self.alpha, 1.0'f32)
  else:
    self.alpha = GuiData.calcNewAlpha(self.alpha, 0.0'f32)
  let progress = client.getServerData().getGameMode().getDestroyProgress()
  if not client.getGuiData().getRcFeedbackOuter().isValid():
    self.buildFeedbackCircle(client)
  if progress > 0.0'f32 or 0.0'f32 >= self.alpha:
    if progress > 0.0'f32:
      let previous = client.getServerData().getGameMode().getOldDestroyProgress()
      ShaderColor.currentShaderColor.setColor(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: self.alpha * 0.8'f32))
      client.getGuiData().getRcFeedbackOuter().render(guiData.getInvFillMat(), 0'u32, 0'u32)
      let matrix = matrixRef.deref()
      let grow = ((progress - previous) * a3 + previous) * 0.5'f32 + 0.5'f32
      for i in 0 .. 7:
        matrix.m[i] = matrix.m[i] * grow
      client.getGuiData().getRcFeedbackInner().render(guiData.getInvFillMat(), 0'u32, 0'u32)
  else:
    let kind = int32(client.getLevel().getHitResult().kind)
    if (kind and not 1'i32) == 2:
      var alpha = self.alpha * 0.4'f32
      if not (alpha < 0.4'f32):
        alpha = 0.4'f32
      ShaderColor.currentShaderColor.setColor(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: alpha))
    else:
      ShaderColor.currentShaderColor.setColor(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: self.alpha * 0.8'f32))
    client.getGuiData().getRcFeedbackOuter().render(guiData.getInvFillMat(), 0'u32, 0'u32)
  destruct(matrixRef)
  true

proc buildFeedbackCircle(self: HudProgressRenderer, client: ClientInstance) {.impl: "hudprogressrenderer_buildFeedbackCircle".} =
  var radius = AppPlatform.singleton().getPixelsPerMillimeter() * cast[float32](0x407ff972'u32)
  if not (radius < 40.0'f32):
    radius = 40.0'f32
  let inner = radius * 0.95'f32
  self.buildOuterFeedbackCircle(client, 24'i32, radius, inner)
  self.buildInnerFeedbackCircle(client, 24'i32, inner)

proc buildOuterFeedbackCircle(self: HudProgressRenderer, client: ClientInstance, a1: int32, a2: float32, a3: float32) {.impl: "hudprogressrenderer_buildOuterFeedbackCircle".} =
  let tessellator = tessInstance()
  tessellator.begin(a1 *% 4)
  if a1 > 0:
    let step = Math.TAU / float32(a1)
    let sinScale = mthSinScale()
    for i in 0'i32 ..< a1:
      let angle = float32(i) * step
      let first = sinScale * angle
      let second = (angle + step) * sinScale
      let cos0 = mthTable(ftoi(first + 16384.0'f32))
      let cos1 = mthTable(ftoi(second + 16384.0'f32))
      let sin0 = mthTable(ftoi(first))
      let sin1 = mthTable(ftoi(second))
      tessellator.vertex(cos0 * a3, sin0 * a3, 0.0'f32)
      tessellator.vertex(cos1 * a3, sin1 * a3, 0.0'f32)
      tessellator.vertex(cos1 * a2, sin1 * a2, 0.0'f32)
      tessellator.vertex(cos0 * a2, sin0 * a2, 0.0'f32)
  let guiData = client.getGuiData()
  var built = tessellator.`end`(nil, false)
  guiData.getRcFeedbackOuter().assign(built)
  destruct(built)

proc buildInnerFeedbackCircle(self: HudProgressRenderer, client: ClientInstance, a1: int32, a2: float32) {.impl: "hudprogressrenderer_buildInnerFeedbackCircle".} =
  let tessellator = tessInstance()
  tessellator.begin(McePrimitiveMode(2), a1 +% 2)
  tessellator.vertex(0.0'f32, 0.0'f32, 0.0'f32)
  if a1 < 0:
    tessellator.beginIndices(0'i32)
  else:
    let step = Math.TAU / float32(a1)
    var k = 0'i32
    while true:
      let angle = float32(k) * step * mthSinScale()
      tessellator.vertex(mthTable(ftoi(angle + 16384.0'f32)) * a2, mthTable(ftoi(angle)) * a2, 0.0'f32)
      if a1 +% k == 0:
        break
      k = k -% 1
    tessellator.beginIndices(0'i32)
    var i = -1'i32
    while true:
      tessellator.triangle(0'u32, cast[uint32](i +% 2), cast[uint32]((i +% 2) mod (a1 +% 1) +% 1))
      i = i +% 1
      if a1 == i:
        break
  let guiData = client.getGuiData()
  var built = tessellator.`end`(nil, false)
  guiData.getRcFeedbackInner().assign(built)
  destruct(built)
