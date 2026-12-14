import api

proc construct(self: var MobEffectsLayout, game: MinecraftGame) {.impl: "mobeffectslayout_construct".} =
  self.game = game
  self.effectCount = 0
  self.unk24 = 0
  self.unk28 = 0
  self.unk2c = 0
  self.offsetToStartingPositionY = 0
  self.offsetToStartingPositionX = 0
  self.width = 0
  self.height = 0
  construct(self.touchArea)
  self.displayInfo = newSeq[EffectDisplayInfo](25)
  for i in 0 ..< 25:
    construct(self.displayInfo[i])

proc updateAnimations(self: var MobEffectsLayout) {.impl: "mobeffectslayout_updateAnimations".} =
  let player = self.game.getPrimaryLocalPlayer()
  let effects = addr player.getAllEffects()
  var i = 0
  while i < self.displayInfo.len:
    if i >= effects[].len:
      return
    let effect = addr effects[][i]
    let info = addr self.displayInfo[i]
    var fading = not (effect[] != MobEffectInstance.NO_EFFECT)
    if not fading and effect[].getDuration() < 1:
      fading = true
    let v = info.unk0
    let step = (1.0'f32 - v) * 0.2'f32
    if fading:
      let x = (-0.01'f32 - step) + v
      info.unk0 = if x > 0.0'f32: x else: 0.0'f32
    else:
      let x = (v + 0.05'f32) + step
      info.unk0 = if x < 1.0'f32: x else: 1.0'f32
    inc i

proc updatePositions(self: var MobEffectsLayout) {.impl: "mobeffectslayout_updatePositions".} =
  let player = self.game.getPrimaryLocalPlayer()
  self.touchArea = RectangleArea(x0: 3.4028234663852886e+38'f32, x1: 1.1754943508222875e-38'f32,
    y0: 3.4028234663852886e+38'f32, y1: 1.1754943508222875e-38'f32)
  let step = self.unk2c +% 4
  let rows = ((self.height -% self.unk24) -% (self.unk2c *% 2 +% 8)) div step
  if rows <= 0:
    return
  let effects = addr player.getAllEffects()
  if effects[].len == 0:
    return
  var count = 0'i32
  var i = 0
  while true:
    let fade = self.displayInfo[i].unk0
    if not (0'f32 >= fade) and MobEffect.mMobEffects[i].hasIcon():
      let column = count div rows
      let y = (count mod rows) *% step +% (self.unk24 +% self.offsetToStartingPositionY)
      let columns = float32(column +% 1)
      let size0 = self.unk2c
      var shift: float32
      var x: int32
      var size: int32
      if self.game.getOptions().isLeftHanded():
        size = self.unk2c
        shift = float32(size) * (fade + -1'f32)
        x = column *% step +% self.offsetToStartingPositionX +% 8
      else:
        shift = float32(size0) * (1'f32 - fade)
        size = self.unk2c
        x = ((-8'i32 -% column *% step) +% self.offsetToStartingPositionX +% self.width) -% size
      self.unk28 = x
      shift = shift + shift
      let slide = columns * shift
      self.displayInfo[i].iconArea = initRectangleArea((slide + -2'f32) + float32(x), float32(y -% 2),
        (slide + 2'f32) + float32(x +% size), float32(y +% size +% 2), true)
      let left = self.unk28
      let side = self.unk2c
      self.displayInfo[i].area = initRectangleArea(float32(left) + slide, float32(y),
        float32(left +% side) + slide, float32(side +% y), true)
      let t = self.touchArea
      let r = self.displayInfo[i].iconArea

      self.touchArea.x0 = if not (t.x0 >= r.x0): t.x0 else: r.x0
      self.touchArea.x1 = if t.x1 > r.x1: t.x1 else: r.x1
      self.touchArea.y0 = if not (t.y0 >= r.y0): t.y0 else: r.y0
      self.touchArea.y1 = if t.y1 > r.y1: t.y1 else: r.y1
      count = count +% 1
    inc i
    if not (i < effects[].len):
      break

proc tick(self: var MobEffectsLayout) {.impl: "mobeffectslayout_tick".} =
  let player = self.game.getPrimaryLocalPlayer()
  if player != nil:
    let count = player.getActiveEffectCount()
    self.updateAnimations()
    self.updatePositions()
    self.game.onMobEffectsChange()
    self.effectCount = count

proc onConfigChanged(self: var MobEffectsLayout, config: Config) {.impl: "mobeffectslayout_onConfigChanged".} =
  let pixels = self.game.getDpadScale()[].millimetersToPixels(10.0'f32)
  let scaled = GuiData.getGuiScale() * 18.0'f32
  let v = if scaled < pixels: scaled else: pixels
  self.unk24 = ftoi(v + v) + 4
  self.unk2c = ftoi(v)

proc getEffectsDisplayInfo(self: var MobEffectsLayout): var seq[EffectDisplayInfo] {.impl: "mobeffectslayout_getEffectsDisplayInfo".} =
  self.displayInfo

proc getTouchArea(self: MobEffectsLayout): RectangleArea {.impl: "mobeffectslayout_getTouchArea".} =
  self.touchArea

proc getWidth(self: MobEffectsLayout): int32 {.impl: "mobeffectslayout_getWidth".} =
  self.width

proc setWidth(self: var MobEffectsLayout, width: int32) {.impl: "mobeffectslayout_setWidth".} =
  self.width = ftoi(float32(width) * GuiData.getGuiScale())

proc getHeight(self: MobEffectsLayout): int32 {.impl: "mobeffectslayout_getHeight".} =
  self.height

proc setHeight(self: var MobEffectsLayout, height: int32) {.impl: "mobeffectslayout_setHeight".} =
  self.height = ftoi(float32(height) * GuiData.getGuiScale())

proc getOffsetToStartingPositionY(self: MobEffectsLayout): int32 {.impl: "mobeffectslayout_getOffsetToStartingPositionY".} =
  self.offsetToStartingPositionY

proc setOffsetToStartingPositionY(self: var MobEffectsLayout, offset: int32) {.impl: "mobeffectslayout_setOffsetToStartingPositionY".} =
  self.offsetToStartingPositionY = offset

proc getOffsetToStartingPositionX(self: MobEffectsLayout): int32 {.impl: "mobeffectslayout_getOffsetToStartingPositionX".} =
  self.offsetToStartingPositionX

proc setOffsetToStartingPositionX(self: var MobEffectsLayout, offset: int32) {.impl: "mobeffectslayout_setOffsetToStartingPositionX".} =
  self.offsetToStartingPositionX = offset
