import gamemath
import api

proc construct(self: CompassItem, name: string, id: int32) {.impl: "compassitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  for i in 0 ..< self.frames.len:
    self.frames[i] = initTextureUVCoordinateSet()
  self.frameCount = 0x20
  self.animatesInToolbar = true

proc populateFrames(self: CompassItem, image: MceImageBuffer) {.impl: "compassitem_populateFrames".} =
  self.frameWidth = cast[int32](image.getImageDescription().width)
  self.frameHeight = cast[int32](image.getImageDescription().height)
  var i = 0'i32
  while i != 0x20:
    self.frames[i].u0 = 0.0'f32
    self.frames[i].u1 = 1.0'f32
    self.frames[i].v0 = float32(i) * 0.03125'f32
    self.frames[i].v1 = float32(i + 1) * 0.03125'f32
    self.frames[i].texWidth = uint16(self.frameWidth and 0xffff)
    self.frames[i].texHeight = uint16(self.frameHeight and 0xffff)
    inc i

proc getIcon(self: CompassItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "compassitem_getIcon".} =
  if inventory:
    return self.icon
  if cast[uint32](frame) < 0x20:
    return addr self.frames[frame]
  addr self.frames[0]

proc getAnimationFrameFor(self: CompassItem, mob: Mob): int32 {.impl: "compassitem_getAnimationFrameFor".} =
  if mob of Player:
    return Player(mob).compassSprite.frame
  0

proc getFrame(self: CompassItemSpriteCalculator): int32 {.impl: "compassitem_getFrame".} = self.frame

proc construct(self: var CompassItemSpriteCalculator) {.impl: "compassitem_constructV2".} =
  self.frame = 0
  self.rot = 0
  self.rotA = 0

proc update(self: var CompassItemSpriteCalculator, entity: Entity, instant: bool) {.impl: "compassitem_update".} =
  let region = entity.getRegion()
  let x = entity.getPos().x
  let z = entity.getPos().z
  self.updateFromPosition(region, x, z, entity.getRotation().y, instant)

proc updateFromPosition(self: var CompassItemSpriteCalculator, region: BlockSource, x: float32, z: float32, yRot: float32, instant: bool) {.impl: "compassitem_updateFromPosition".} =
  let pi = Math.PI
  var target: float32
  if not region.getDimensionConst().isNaturalDimension():
    target = (pi + pi) * Math.random()
  else:
    let spawn = region.getLevel().getSharedSpawnPos()
    let yaw = ftoi(yRot)
    let angle = float32(yaw - (yaw div 0x168) * 0x168 - 0x5a) * 0.0055555556900799274'f32 * pi
    target = arctan2(float32(spawn.z) - z, float32(spawn.x) - x) - angle
  var rot = target
  if instant:
    self.rot = target
    self.rotA = 0.0'f32
  else:
    var d = target - self.rot
    let twoPi = pi + pi
    while not (d >= -pi):
      d = d + twoPi
    while pi <= d:
      d = d - twoPi
    let clamped = if d > -1.0'f32: d else: -1.0'f32
    let step = if 1.0'f32 < d: 0.10000000149011612'f32 else: clamped * 0.10000000149011612'f32
    self.rotA = (step + self.rotA) * 0.800000011920929'f32
    self.rot = self.rot + self.rotA
    rot = self.rot
  var i = ftoi((rot / (pi + pi) + 1.0'f32) * 32.0'f32)
  var f: int32
  while true:
    f = i mod 0x20
    i = f + 0x20
    if not (f < 0):
      break
  self.frame = f

proc calculateFrame(T: typedesc[CompassItemSpriteCalculator], region: BlockSource, pos: Vec3, yRot: float32): int32 {.impl: "compassitem_calculateFrame".} =
  CompassItemSpriteCalculator.shared.updateFromPosition(region, pos.x, pos.z, yRot, true)
  CompassItemSpriteCalculator.shared.frame

proc calculateFrame(T: typedesc[CompassItemSpriteCalculator], region: BlockSource, x: float32, z: float32, yRot: float32): int32 {.impl: "compassitem_calculateFrameV2".} =
  CompassItemSpriteCalculator.shared.updateFromPosition(region, x, z, yRot, true)
  CompassItemSpriteCalculator.shared.frame

proc destruct(self: CompassItem) {.impl: "compassitem_destruct".} = Item_destruct(self)
