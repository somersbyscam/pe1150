import gamemath
import api
from ui/legacy/guidata import backgroundSize

proc construct(self: SpriteComponent, owner: UIControl) {.impl: "spritecomponent_construct".} =
  construct(RenderableComponent(self), owner)
  self.texture = newMceTexturePtr()
  self.materialName = "ui_textured_and_glcolor"
  self.grayscaleMaterialName = "ui_grayscale"
  construct(self.nineSliceSize)
  self.clipDirection = UiClipDirection(0)
  self.tiledScale = GlmVec2(x: 1.0'f32, y: 1.0'f32)
  self.clipRatio = 0
  self.clipPixelPerfect = true
  self.pixelPerfect = true
  self.keepRatio = true
  self.zipFolder = ""
  self.color = Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 1.0'f32)

proc destruct(self: SpriteComponent) {.impl: "spritecomponent_destruct".} = discard

proc clone(self: SpriteComponent, owner: UIControl): UIComponent {.impl: "spritecomponent_clone".} =
  let copy = newSpriteComponent(owner)
  copy.resourceLocation = self.resourceLocation
  copy.uv = self.uv
  copy.uvSize = self.uvSize
  copy.color = self.color
  copy.nineSliceSize = self.nineSliceSize
  copy.clipDirection = self.clipDirection
  copy.tiledScale = self.tiledScale
  copy.clipRatio = self.clipRatio
  copy.clipPixelPerfect = self.clipPixelPerfect
  copy.tiled = self.tiled
  copy.unk70Bit2 = self.unk70Bit2
  copy.pixelPerfect = self.pixelPerfect
  copy.keepRatio = self.keepRatio
  copy.materialName = self.materialName
  copy.grayscaleMaterialName = self.grayscaleMaterialName
  copy.grayscaleEnabled = self.grayscaleEnabled
  copy.forceReloadTexture = self.forceReloadTexture
  copy

type SpriteDraw = proc (a0: GlmVec2, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2) {.closure, raises: [].}

proc keepRatioRect(position: var GlmVec2, size: var GlmVec2, uvSize: GlmVec2) =
  const epsilon = cast[float32](0x34000000'u32)
  var ratio = size.x / uvSize.x
  let ratioY = size.y / uvSize.y
  if epsilon < abs(ratio - ratioY):
    ratio = minss(ratio, ratioY)
    let width = ratio * uvSize.x
    let height = ratio * uvSize.y
    position.x = (size.x - width) * 0.5'f32 + position.x
    position.y = (size.y - height) * 0.5'f32 + position.y
    size = GlmVec2(x: width, y: height)

proc slice(px, py, sx, sy, u, v, us, vs: float32): NinesliceInfoSlice =
  NinesliceInfoSlice(position: GlmVec2(x: px, y: py), size: GlmVec2(x: sx, y: sy), uv: GlmVec2(x: u, y: v),
    uvSize: GlmVec2(x: us, y: vs))

proc clampUnit(raw: float32): float32 =
  if 1.0'f32 < raw: 1.0'f32
  elif raw > 0.0'f32: raw
  else: 0.0'f32

proc tileEdge(self: SpriteComponent, sink: var seq[NinesliceInfoSlice], x0, endX, y0, endY, unitW, unitH: float32,
    uv: GlmVec2) =

  if x0 >= endX:
    return
  let tileW = self.tiledScale.x * unitW
  let stepX = abs(tileW)
  var x = x0
  if y0 >= endY:

    while true:
      x = x + stepX
      if x >= endX:
        return
  let tileH = self.tiledScale.y * unitH
  let stepY = abs(tileH)
  while true:
    let fx = clampUnit((endX - x) / tileW)
    let w = fx * tileW
    let uw = fx * unitW
    var y = y0
    while true:
      let fy = clampUnit((endY - y) / tileH)
      sink.add slice(x, y, w, fy * tileH, uv.x, uv.y, uw, fy * unitH)
      y = y + stepY
      if y >= endY:
        break
    x = x + stepX
    if x >= endX:
      break

proc render(self: SpriteComponent, ctx: UIRenderContext) {.impl: "spritecomponent_render".} =
  let self {.cursor.} = self
  let ctx {.cursor.} = ctx
  if self.clipDirection != UiClipDirection(0) and not (self.clipRatio < 1.0'f32 or self.clipRatio > 1.0'f32):
    return
  if not (self.texture.toBool() and self.texture.deref2()[].isCreated()):
    let reload = self.forceReloadTexture and not self.unk70Bit8
    if self.zipFolder.len == 0:
      self.texture.assign(ctx.getTexture(self.resourceLocation, reload))
    else:
      self.texture.assign(ctx.getZippedTexture(self.zipFolder, self.resourceLocation, reload))
  if not self.texture.toBool():
    return
  if not self.texture.deref2()[].isCreated():
    return
  self.unk70Bit8 = true
  var uvSize = self.uvSize
  if not (uvSize.x < 0.0'f32 or uvSize.x > 0.0'f32) and not (uvSize.y < 0.0'f32 or uvSize.y > 0.0'f32):
    let description = self.texture.deref2()[].getDescription()
    uvSize = GlmVec2(x: float32(float64(description.width)), y: float32(float64(description.height)))
  if not self.unk70Bit2:
    let draw: SpriteDraw = proc (a0: GlmVec2, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2) {.closure, raises: [].} =
      ctx.drawImage(self.texture, a0, a1, a2, a3)
    if self.clipDirection != UiClipDirection(0) and not (0.0'f32 >= self.clipRatio):
      self.drawClipped(self.getOwner().getPosition(), self.getOwner().getSize(), self.uv, self.uvSize, draw)
    elif not self.tiled:
      var position = self.getOwner().getPosition()
      var size = self.getOwner().getSize()
      if self.keepRatio:
        keepRatioRect(position, size, uvSize)
      ctx.drawImage(self.texture, position, size, self.uv, uvSize)
    else:
      self.drawTiled(self.getOwner().getPosition(), self.getOwner().getSize(), self.uv, self.uvSize, draw)
    return
  let position = self.getOwner().getPosition()
  let size = self.getOwner().getSize()
  if uvSize.x == 1 and uvSize.y == 1 and position.x == 0 and position.y == 0 and
      not self.tiled and self.clipDirection == UiClipDirection(0) and ctx of MinecraftUIRenderContext:
    let background = MinecraftUIRenderContext(ctx).client.backgroundSize(size)
    if background.x != size.x or background.y != size.y:
      ctx.drawImage(self.texture, position, background, self.uv, uvSize)
      return
  var sliceL, sliceT, sliceR, sliceB = 0.0'f32

  if size.x < 0.0'f32 or size.x > 0.0'f32:
    sliceL = self.nineSliceSize.unk0
    sliceR = self.nineSliceSize.unk8
  if size.y < 0.0'f32 or size.y > 0.0'f32:
    sliceT = self.nineSliceSize.unk4
    sliceB = self.nineSliceSize.unkc
  let x1 = size.x + position.x
  let y1 = size.y + position.y
  let innerLeft = position.x + sliceL
  let innerTop = position.y + sliceT
  let innerRight = x1 - sliceR
  let innerBottom = y1 - sliceB
  let centerW = ((-sliceL) - sliceR) + size.x
  let centerH = ((-sliceT) - sliceB) + size.y
  let u0 = self.uv.x
  let v0 = self.uv.y
  let u1 = u0 + uvSize.x
  let v1 = v0 + uvSize.y
  let uInner = u0 + sliceL
  let vInner = v0 + sliceT
  let uRight = u1 - sliceR
  let vBottom = v1 - sliceB
  let uvCenterW = (uvSize.x - sliceL) - sliceR
  let uvCenterH = (uvSize.y - sliceT) - sliceB
  let midW = (size.x - sliceL) - sliceR
  let midH = (size.y - sliceT) - sliceB
  let clip = int32(self.clipDirection) and 0xff
  let ratio = self.clipRatio
  let ratioIsZero = not (ratio < 0.0'f32 or ratio > 0.0'f32)
  var info: NinesliceInfo
  if clip == 0 or ratioIsZero:
    info.corners[0] = slice(position.x, position.y, sliceL, sliceT, u0, v0, sliceL, sliceT)
    info.corners[2] = slice(position.x, innerBottom, sliceL, sliceB, u0, vBottom, sliceL, sliceB)
    info.corners[1] = slice(innerRight, position.y, sliceR, sliceT, uRight, v0, sliceR, sliceT)
    info.corners[3] = slice(innerRight, innerBottom, sliceR, sliceB, uRight, vBottom, sliceR, sliceB)
  if not self.tiled:
    if clip == 1 and not (0.0'f32 >= ratio):
      info.corners[0] = slice(position.x, position.y, sliceL, sliceT, u0, v0, sliceL, sliceT)
      info.corners[2] = slice(position.x, innerBottom, sliceL, sliceB, u0, vBottom, sliceL, sliceB)
      info.unk80.add slice(position.x, innerTop, sliceL, midH, u0, vInner, sliceL, uvCenterH)
      info.unk8c.add slice(innerLeft, position.y, midW, sliceT, uInner, v0, uvCenterW, sliceT)
      info.unka4.add slice(innerLeft, innerBottom, midW, sliceB, uInner, vBottom, uvCenterW, sliceB)
    elif clip == 0 or ratioIsZero:
      info.unk80.add slice(position.x, innerTop, sliceL, midH, u0, vInner, sliceL, uvCenterH)
      info.unk98.add slice(innerRight, innerTop, sliceR, midH, uRight, vInner, sliceR, uvCenterH)
      info.unk8c.add slice(innerLeft, position.y, midW, sliceT, uInner, v0, uvCenterW, sliceT)
      info.unka4.add slice(innerLeft, innerBottom, midW, sliceB, uInner, vBottom, uvCenterW, sliceB)
  else:
    let endY = midH + innerTop
    let endX = midW + innerLeft
    self.tileEdge(info.unk80, position.x, innerLeft, innerTop, endY, sliceL, uvCenterH, GlmVec2(x: u0, y: vInner))
    self.tileEdge(info.unk98, innerRight, x1, innerTop, endY, sliceR, uvCenterH, GlmVec2(x: uRight, y: vInner))
    self.tileEdge(info.unk8c, innerLeft, endX, position.y, innerTop, uvCenterW, sliceT, GlmVec2(x: uInner, y: v0))
    self.tileEdge(info.unka4, innerLeft, endX, innerBottom, y1, uvCenterW, sliceB, GlmVec2(x: uInner, y: vBottom))
  if self.tiled and (uvCenterW < 0.0'f32 or uvCenterW > 0.0'f32) and (uvCenterH < 0.0'f32 or uvCenterH > 0.0'f32):
    let endX = centerW + innerLeft
    if not (innerLeft >= endX):
      let tileW = self.tiledScale.x * uvCenterW
      let tileH = self.tiledScale.y * uvCenterH
      let endY = centerH + innerTop
      let stepX = abs(tileW)
      let stepY = abs(tileH)
      var x = innerLeft
      while true:
        if not (innerTop >= endY):
          let fx = clampUnit((endX - x) / tileW)
          let uw = uvCenterW * fx
          let w = fx * tileW
          var y = innerTop
          while true:
            let fy = clampUnit((endY - y) / tileH)
            info.unkb0.add slice(x, y, w, fy * tileH, uInner, vInner, uw, uvCenterH * fy)
            y = y + stepY
            if y >= endY:
              break
        x = x + stepX
        if x >= endX:
          break
  elif clip == 0:
    info.unkb0.add slice(innerLeft, innerTop, centerW, centerH, uInner, vInner, uvCenterW, uvCenterH)
  else:
    var center: seq[NinesliceInfoSlice]
    self.drawClipped(GlmVec2(x: innerLeft, y: innerTop), GlmVec2(x: centerW, y: centerH), GlmVec2(x: uInner, y: vInner),
      GlmVec2(x: uvCenterW, y: uvCenterH), proc (p0: GlmVec2, p1: GlmVec2, p2: GlmVec2, p3: GlmVec2) {.closure, raises: [].} =
        center.add NinesliceInfoSlice(position: p0, size: p1, uv: p2, uvSize: p3))
    info.unkb0 = center
  ctx.drawNineslice(self.texture, info)

proc getZipFolder(self: SpriteComponent): string {.impl: "spritecomponent_getZipFolder".} = self.zipFolder

proc getResourceLocation(self: SpriteComponent): ResourceLocation {.impl: "spritecomponent_getResourceLocation".} = self.resourceLocation

proc drawTiled(self: SpriteComponent, a0: GlmVec2, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2, images: var seq[ImageInfo]) {.impl: "spritecomponent_drawTiled".} =
  let sink = addr images
  self.drawTiled(a0, a1, a2, a3, proc (p0: GlmVec2, p1: GlmVec2, p2: GlmVec2, p3: GlmVec2) {.closure, raises: [].} =
    sink[].add ImageInfo(position: p0, size: p1, uv: p2, uvSize: p3))

proc drawClipped(self: SpriteComponent, a0: GlmVec2, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2, images: var seq[ImageInfo]) {.impl: "spritecomponent_drawClipped".} =
  let sink = addr images
  self.drawClipped(a0, a1, a2, a3, proc (p0: GlmVec2, p1: GlmVec2, p2: GlmVec2, p3: GlmVec2) {.closure, raises: [].} =
    sink[].add ImageInfo(position: p0, size: p1, uv: p2, uvSize: p3))

proc drawClipped(self: SpriteComponent, ctx: UIRenderContext, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2, a4: GlmVec2) {.impl: "spritecomponent_drawClippedV2".} =
  let self {.cursor.} = self
  let ctx {.cursor.} = ctx
  self.drawClipped(a1, a2, a3, a4, proc (p0: GlmVec2, p1: GlmVec2, p2: GlmVec2, p3: GlmVec2) {.closure, raises: [].} =
    ctx.drawImage(self.texture, p0, p1, p2, p3))

proc drawTiled(self: SpriteComponent, ctx: UIRenderContext, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2, a4: GlmVec2) {.impl: "spritecomponent_drawTiledV2".} =
  let self {.cursor.} = self
  let ctx {.cursor.} = ctx
  self.drawTiled(a1, a2, a3, a4, proc (p0: GlmVec2, p1: GlmVec2, p2: GlmVec2, p3: GlmVec2) {.closure, raises: [].} =
    ctx.drawImage(self.texture, p0, p1, p2, p3))

proc drawKeepRatio(self: SpriteComponent, ctx: UIRenderContext, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2, a4: GlmVec2) {.impl: "spritecomponent_drawKeepRatio".} =
  var position = a1
  var size = a2
  keepRatioRect(position, size, a4)
  ctx.drawImage(self.texture, position, size, a3, a4)

proc update(self: SpriteComponent, measure: UIMeasureStrategy): bool {.impl: "spritecomponent_update".} = false

proc overridesLayoutAxisOffset(self: SpriteComponent, variableType: LayoutVariableType): bool {.impl: "spritecomponent_overridesLayoutAxisOffset".} = false

proc getLayoutAxisOffsetOverride(self: SpriteComponent, variableType: LayoutVariableType): float32 {.impl: "spritecomponent_getLayoutAxisOffsetOverride".} = 0.0'f32

proc setResourceLocation(self: SpriteComponent, location: ResourceLocation) {.impl: "spritecomponent_setResourceLocation".} =
  self.resourceLocation = location
  if self.texture.toBool():
    if self.resourceLocation.path == self.texture.resourceLocation.path:
      return
    self.texture.assign(newMceTexturePtr())

proc getMaterialName(self: SpriteComponent): string {.impl: "spritecomponent_getMaterialName".} =
  if self.grayscaleEnabled:
    self.grayscaleMaterialName
  else:
    self.materialName

proc getUV(self: SpriteComponent): GlmVec2 {.impl: "spritecomponent_getUV".} = self.uv

proc setUV(self: SpriteComponent, uv: GlmVec2) {.impl: "spritecomponent_setUV".} = self.uv = uv

proc getUVSize(self: SpriteComponent): GlmVec2 {.impl: "spritecomponent_getUVSize".} = self.uvSize

proc setUVSize(self: SpriteComponent, size: GlmVec2) {.impl: "spritecomponent_setUVSize".} = self.uvSize = size

proc getColor(self: SpriteComponent): Color {.impl: "spritecomponent_getColor".} = self.color

proc setColor(self: SpriteComponent, color: Color) {.impl: "spritecomponent_setColor".} = self.color = color

proc getNineSliceSize(self: SpriteComponent): UiSliceSize {.impl: "spritecomponent_getNineSliceSize".} = self.nineSliceSize

proc setNineSliceSize(self: SpriteComponent, size: UiSliceSize) {.impl: "spritecomponent_setNineSliceSize".} =
  self.nineSliceSize = size
  if zfNe(0'f32, size.unk0) or zfNe(0'f32, size.unk4) or zfNe(0'f32, size.unk8) or zfNe(0'f32, size.unkc):
    self.unk70Bit2 = true

proc getTiled(self: SpriteComponent): bool {.impl: "spritecomponent_getTiled".} = self.tiled

proc setTiled(self: SpriteComponent, tiled: bool) {.impl: "spritecomponent_setTiled".} = self.tiled = tiled

proc getClipRatio(self: SpriteComponent): float32 {.impl: "spritecomponent_getClipRatio".} = self.clipRatio

proc setClipRatio(self: SpriteComponent, ratio: float32) {.impl: "spritecomponent_setClipRatio".} = self.clipRatio = ratio

proc getClipDirection(self: SpriteComponent): UiClipDirection {.impl: "spritecomponent_getClipDirection".} = self.clipDirection

proc setClipDirection(self: SpriteComponent, direction: UiClipDirection) {.impl: "spritecomponent_setClipDirection".} = self.clipDirection = direction

proc getGrayscaleEnabled(self: SpriteComponent): bool {.impl: "spritecomponent_getGrayscaleEnabled".} = self.grayscaleEnabled

proc setGrayscaleEnabled(self: SpriteComponent, enabled: bool) {.impl: "spritecomponent_setGrayscaleEnabled".} = self.grayscaleEnabled = enabled

proc setClipPixelPerfect(self: SpriteComponent, value: bool) {.impl: "spritecomponent_setClipPixelPerfect".} = self.clipPixelPerfect = value

proc setPixelPerfect(self: SpriteComponent, value: bool) {.impl: "spritecomponent_setPixelPerfect".} = self.pixelPerfect = value

proc setKeepRatio(self: SpriteComponent, value: bool) {.impl: "spritecomponent_setKeepRatio".} = self.keepRatio = value

proc getTexture(self: SpriteComponent): var MceTexturePtr {.impl: "spritecomponent_getTexture".} = self.texture

proc setZipFolder(self: SpriteComponent, folder: string) {.impl: "spritecomponent_setZipFolder".} = self.zipFolder = folder

proc setTiledScale(self: SpriteComponent, scale: GlmVec2) {.impl: "spritecomponent_setTiledScale".} = self.tiledScale = scale

proc getTiledScale(self: SpriteComponent): GlmVec2 {.impl: "spritecomponent_getTiledScale".} = self.tiledScale

proc setForceReloadTexture(self: SpriteComponent, value: bool) {.impl: "spritecomponent_setForceReloadTexture".} = self.forceReloadTexture = value

proc drawClipped(self: SpriteComponent, a0: GlmVec2, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2, draw: proc (a0: GlmVec2, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2) {.closure, raises: [].}) {.impl: "spritecomponent_drawClippedV3".} =
  var position = a0
  var size = a1
  var uv = a2
  var uvSize = a3
  let direction = int32(self.clipDirection)
  var fx = 0.0'f32
  var fy = 0.0'f32
  if not self.clipPixelPerfect:
    if direction == 1 or direction == 2:
      fx = self.clipRatio
    elif direction == 3 or direction == 4:
      fy = self.clipRatio
    elif direction == 5:
      fy = self.clipRatio
      fx = fy
  else:
    if direction == 1 or direction == 2:
      fx = float32(ftoiFloor(self.clipRatio * uvSize.x)) / uvSize.x
    elif direction == 3 or direction == 4:
      fy = float32(ftoiFloor(self.clipRatio * uvSize.y)) / uvSize.y
    elif direction == 5:
      fy = float32(ftoiFloor(uvSize.y * self.clipRatio)) / uvSize.y
      fx = float32(ftoiFloor(self.clipRatio * uvSize.x)) / uvSize.x
  case direction
  of 1, 3, 5:
    if direction == 5:
      position.x = position.x + fx * 0.5'f32 * size.x
      position.y = position.y + 0.5'f32 * fy * size.y
      uv.x = uv.x + fx * 0.5'f32 * uvSize.x
      uv.y = uv.y + 0.5'f32 * fy * uvSize.y
    size.y = size.y - size.y * fy
    size.x = size.x - size.x * fx
    uvSize.x = uvSize.x - fx * uvSize.x
    uvSize.y = uvSize.y - fy * uvSize.y
  of 2, 4:
    position.x = position.x + size.x * fx
    position.y = position.y + size.y * fy
    uv.x = uv.x + fx * uvSize.x
    uv.y = uv.y + fy * uvSize.y
    size.x = size.x - size.x * fx
    size.y = size.y - size.y * fy
    uvSize.x = uvSize.x - fx * uvSize.x
    uvSize.y = uvSize.y - fy * uvSize.y
  else:
    discard
  draw(position, size, uv, uvSize)

proc debugPixelSizeCheck(self: SpriteComponent) {.impl: "spritecomponent_debugPixelSizeCheck".} =
  const epsilon = cast[float32](0x34000000'u32)
  if not self.unk70Bit6 or self.unk70Bit2:
    return
  let size = self.getOwner().getSize()
  let ratioX = size.x / self.uvSize.x
  let ratioY = size.y / self.uvSize.y
  if self.pixelPerfect:
    if epsilon < abs(ratioX - float32(ftoi(round(ratioX)))) or epsilon < abs(ratioY - float32(ftoi(round(ratioY)))):

      self.unk70Bit6 = false
  if self.keepRatio and epsilon < abs(ratioX - ratioY):
    self.unk70Bit6 = false

proc drawTiled(self: SpriteComponent, a0: GlmVec2, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2, draw: proc (a0: GlmVec2, a1: GlmVec2, a2: GlmVec2, a3: GlmVec2) {.closure, raises: [].}) {.impl: "spritecomponent_drawTiledV3".} =
  var x = a0.x
  let endX = a1.x + x
  if not (x < endX):
    return
  let tileWidth = self.tiledScale.x * a3.x
  let tileHeight = self.tiledScale.y * a3.y
  var y = a0.y
  let endY = y + a1.y
  let stepX = abs(tileWidth)
  let stepY = abs(tileHeight)
  while true:

    if not (y >= endY):
      let rawX = (endX - x) / tileWidth
      let partX = if 1.0'f32 < rawX: 1.0'f32 elif rawX > 0.0'f32: rawX else: 0.0'f32
      let width = partX * tileWidth
      while true:
        let rawY = (endY - y) / tileHeight
        let partY = if 1.0'f32 < rawY: 1.0'f32 elif rawY > 0.0'f32: rawY else: 0.0'f32
        draw(GlmVec2(x: x, y: y), GlmVec2(x: width, y: partY * tileHeight), a2, GlmVec2(x: a3.x * partX, y: partY * a3.y))
        y = y + stepY
        if y >= endY:
          break
    x = x + stepX
    if endX <= x:
      break
    y = a0.y
