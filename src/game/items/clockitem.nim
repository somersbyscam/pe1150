import api

proc construct(self: ClockItem, name: string, id: int32) {.impl: "clockitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  for i in 0 ..< self.frames.len:
    self.frames[i] = initTextureUVCoordinateSet()
  self.frameCount = 0x40
  self.animatesInToolbar = true

proc populateFrames(self: ClockItem, image: MceImageBuffer) {.impl: "clockitem_populateFrames".} =
  self.frameWidth = cast[int32](image.getImageDescription().width)
  self.frameHeight = cast[int32](image.getImageDescription().height)
  var i = 0'i32
  while i != 0x40:
    self.frames[i].u0 = 0.0'f32
    self.frames[i].u1 = 1.0'f32
    self.frames[i].v0 = float32(i) * 0.015625'f32
    self.frames[i].v1 = float32(i + 1) * 0.015625'f32
    self.frames[i].texWidth = uint16(self.frameWidth and 0xffff)
    self.frames[i].texHeight = uint16(self.frameHeight and 0xffff)
    inc i

proc getIcon(self: ClockItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "clockitem_getIcon".} =
  if inventory:
    return self.icon
  if cast[uint32](frame) < 0x40:
    return addr self.frames[frame]
  addr self.frames[0]

proc getAnimationFrameFor(self: ClockItem, mob: Mob): int32 {.impl: "clockitem_getAnimationFrameFor".} =
  if mob of Player:
    return Player(mob).clockSprite.frame
  0

proc getFrame(self: ClockItemSpriteCalculator): int32 {.impl: "clockitem_getFrame".} = self.frame

proc construct(self: var ClockItemSpriteCalculator) {.impl: "clockitem_constructV2".} =
  self.frame = 0
  self.rot = 0
  self.rotA = 0

proc update(self: var ClockItemSpriteCalculator, entity: Entity, instant: bool) {.impl: "clockitem_update".} =
  let region = entity.getRegion()
  self.update(region, entity.getPos(), instant)

proc update(self: var ClockItemSpriteCalculator, region: BlockSource, pos: Vec3, instant: bool) {.impl: "clockitem_updateV2".} =
  var target: float32
  if not region.getDimensionConst().isNaturalDimension():
    target = (Math.PI + Math.PI) * Math.random()
  else:
    target = region.getDimension().getTimeOfDay(1.0'f32)
  var rot = target
  if instant:
    self.rot = target
    self.rotA = 0.0'f32
  else:
    var d = target - self.rot
    while not (d >= -0.5'f32):
      d = d + 1.0'f32
    while 0.5'f32 <= d:
      d = d + -1.0'f32
    let clamped = if d > -1.0'f32: d else: -1.0'f32
    let step = if 1.0'f32 < d: 0.10000000149011612'f32 else: clamped * 0.10000000149011612'f32
    self.rotA = (step + self.rotA) * 0.800000011920929'f32
    self.rot = self.rot + self.rotA
    rot = self.rot
  var i = ftoi((rot + 1.0'f32) * 64.0'f32)
  var f: int32
  while true:
    f = i mod 0x40
    i = f + 0x40
    if not (f < 0):
      break
  self.frame = f

proc calculateFrame(T: typedesc[ClockItemSpriteCalculator], entity: Entity): int32 {.impl: "clockitem_calculateFrame".} =
  let region = entity.getRegion()
  ClockItemSpriteCalculator.calculateFrame(region, entity.getPos())

proc calculateFrame(T: typedesc[ClockItemSpriteCalculator], region: BlockSource, pos: Vec3): int32 {.impl: "clockitem_calculateFrameV2".} =
  if not region.getDimensionConst().isNaturalDimension():
    ClockItemSpriteCalculator.shared.rot = (Math.PI + Math.PI) * Math.random()
  else:
    ClockItemSpriteCalculator.shared.rot = region.getDimension().getTimeOfDay(1.0'f32)
  ClockItemSpriteCalculator.shared.rotA = 0.0'f32
  var i = ftoi((ClockItemSpriteCalculator.shared.rot + 1.0'f32) * 64.0'f32)
  var f: int32
  while true:
    f = i mod 0x40
    i = f + 0x40
    if not (f < 0):
      break
  ClockItemSpriteCalculator.shared.frame = f
  f

proc destruct(self: ClockItem) {.impl: "clockitem_destruct".} = Item_destruct(self)
