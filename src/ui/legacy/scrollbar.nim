import api

proc createMouseScrollBars(self: var ScrollBar) {.impl: "scrollbar_createMouseScrollBars".} =
  new(self.unk44)
  construct(self.unk44[])
  new(self.unk4c)
  construct(self.unk4c[])

proc update(self: var ScrollBar, rect: IntRectangle, a1: float32, a2: int32) {.impl: "scrollbar_update".} =
  let base = (self.margin1c - float32(a2 div 2)) + float32(rect.width +% rect.x)
  let track = self.unk4c
  let left = track.unk0 + base
  track.area.x0 = left
  track.area.x1 = left + float32(a2)
  let top = track.unk4 + float32(rect.y)
  let topMargin = self.margin24
  let trackTop = top + topMargin
  track.area.y0 = trackTop
  let bottomMargin = self.margin20
  let trackBottom = float32(rect.height) + bottomMargin + top
  track.area.y1 = trackBottom
  let thumb = self.unk44
  let thumbLeft = base + thumb.unk0
  thumb.area.x0 = thumbLeft
  thumb.area.x1 = thumbLeft + float32(a2)
  let length = (trackBottom - trackTop) * self.scale
  let thumbTop = ((bottomMargin - length) + float32(rect.height)) * a1 + (1.0'f32 - a1) * topMargin + float32(rect.y)
  thumb.area.y0 = thumbTop
  thumb.area.y1 = thumbTop + length

proc render(self: var ScrollBar, game: MinecraftGame, a1: bool) {.impl: "scrollbar_render".} =
  var alpha = 1.0'f32
  if not a1:
    alpha = self.unk14
    if alpha <= 0.0'f32:
      return
  let color = Color(r: cast[float32](0x3f2aaaab'u32), g: cast[float32](0x3f2aaaab'u32), b: cast[float32](0x3f2aaaab'u32), a: float32(ftoi(alpha * 255.0'f32) and 0xff) * cast[float32](0x3b808081'u32))
  if a1:
    if self.unk44.unk30 == nil:
      let factory = initNinePatchFactory(game.getTextures(), ResourceLocation(path: "textures/gui/gui"))
      let thumb = self.unk44
      if thumb.unk30 == nil:
        thumb.unk30 = factory.createSymmetrical(IntRectangle(x: 236, y: 64, width: 17, height: 17), 1, 4,
          thumb.area.x1 - thumb.area.x0, thumb.area.y1 - thumb.area.y0)
      let track = self.unk4c
      if track.unk30 == nil:
        var rect = IntRectangle(x: 229, y: 0, width: 7, height: 7)
        var flag = 0'i32
        if int32(self.renderColorType) == 2:
          rect = IntRectangle(x: 200, y: 46, width: 16, height: 16)
          flag = 1
        track.unk30 = factory.createSymmetrical(rect, flag, 1, track.area.x1 - track.area.x0, track.area.y1 - track.area.y0)
    self.unk4c.unk30.draw(Tessellator.instance, self.unk4c.area.x0, self.unk4c.area.y0)
    self.unk44.unk30.draw(Tessellator.instance, self.unk44.area.x0, self.unk44.area.y0)
  else:
    ScreenRenderer.singleton()[].fill(self.unk0, self.unk4, self.unk8 + self.unk0, self.unkc + self.unk4, color)

proc updateScale(self: var ScrollBar, scale: float32) {.impl: "scrollbar_updateScale".} =
  self.scale = scale

proc construct(self: var ScrollBar) {.impl: "scrollbar_construct".} =
  self.unk0 = 0
  self.unk4 = 0
  self.unk8 = 0
  self.unkc = 0
  self.scale = 1.0
  self.unk14 = 0
  self.unk18 = -1
  self.margin1c = 0
  self.margin20 = 0
  self.margin24 = 0
  self.unk28 = false
  self.renderColorType = ScrollBarRenderColorType(0)
  self.unk30 = nil
  self.unk44 = nil
  self.unk4c = nil

proc destruct(self: var ScrollBar) {.impl: "scrollbar_destruct".} =
  self.unk4c = nil
  self.unk44 = nil
  self.unk30 = nil

proc setMarginsPixelOffsets(self: var ScrollBar, a0: float32, a1: float32, a2: float32) {.impl: "scrollbar_setMarginsPixelOffsets".} =
  self.margin1c = a0
  self.margin24 = a1
  self.margin20 = a2

proc setRenderColorType(self: var ScrollBar, colorType: ScrollBarRenderColorType) {.impl: "scrollbar_setRenderColorType".} =
  self.renderColorType = colorType
