import gamemath
import api
import gfxmodelstypes

proc construct(self: EnderDragonModel, geometry: GeometryPtr) {.impl: "enderdragonmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "ender_dragon")
  construct(self.head, 0, 0, 64, 32)
  construct(self.neck, 0, 0, 64, 32)
  construct(self.jaw, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.rearleg, 0, 0, 64, 32)
  construct(self.rearleg1, 0, 0, 64, 32)
  construct(self.frontleg, 0, 0, 64, 32)
  construct(self.frontleg1, 0, 0, 64, 32)
  construct(self.rearlegtip, 0, 0, 64, 32)
  construct(self.rearlegtip1, 0, 0, 64, 32)
  construct(self.frontlegtip, 0, 0, 64, 32)
  construct(self.frontlegtip1, 0, 0, 64, 32)
  construct(self.rearfoot, 0, 0, 64, 32)
  construct(self.rearfoot1, 0, 0, 64, 32)
  construct(self.frontfoot, 0, 0, 64, 32)
  construct(self.frontfoot1, 0, 0, 64, 32)
  construct(self.wing, 0, 0, 64, 32)
  construct(self.wing1, 0, 0, 64, 32)
  construct(self.wingtip, 0, 0, 64, 32)
  construct(self.wingtip1, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.neck)
  self.registerParts(self.jaw)
  self.registerParts(self.body)
  self.registerParts(self.rearleg)
  self.registerParts(self.rearleg1)
  self.registerParts(self.frontleg)
  self.registerParts(self.frontleg1)
  self.registerParts(self.rearlegtip)
  self.registerParts(self.rearlegtip1)
  self.registerParts(self.frontlegtip)
  self.registerParts(self.frontlegtip1)
  self.registerParts(self.rearfoot)
  self.registerParts(self.rearfoot1)
  self.registerParts(self.frontfoot)
  self.registerParts(self.frontfoot1)
  self.registerParts(self.wing)
  self.registerParts(self.wingtip)
  self.registerParts(self.wing1)
  self.registerParts(self.wingtip1)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.neck.load(geometry, "neck", nil)
  discard self.jaw.load(geometry, "jaw", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.rearleg.load(geometry, "rearleg", nil)
  discard self.rearleg1.load(geometry, "rearleg1", nil)
  discard self.frontleg.load(geometry, "frontleg", nil)
  discard self.frontleg1.load(geometry, "frontleg1", nil)
  discard self.rearlegtip.load(geometry, "rearlegtip", nil)
  discard self.rearlegtip1.load(geometry, "rearlegtip1", nil)
  discard self.frontlegtip.load(geometry, "frontlegtip", nil)
  discard self.frontlegtip1.load(geometry, "frontlegtip1", nil)
  discard self.rearfoot.load(geometry, "rearfoot", nil)
  discard self.rearfoot1.load(geometry, "rearfoot1", nil)
  discard self.frontfoot.load(geometry, "frontfoot", nil)
  discard self.frontfoot1.load(geometry, "frontfoot1", nil)
  discard self.wing.load(geometry, "wing", nil)
  discard self.wingtip.load(geometry, "wingtip", nil)
  discard self.wing1.load(geometry, "wing1", nil)
  discard self.wingtip1.load(geometry, "wingtip1", nil)
  self.head.addChild(addr self.jaw)
  self.wing.addChild(addr self.wingtip)
  self.wing1.addChild(addr self.wingtip1)
  self.frontleg.addChild(addr self.frontlegtip)
  self.frontlegtip.addChild(addr self.frontfoot)
  self.frontleg1.addChild(addr self.frontlegtip1)
  self.frontlegtip1.addChild(addr self.frontfoot1)
  self.rearleg.addChild(addr self.rearlegtip)
  self.rearlegtip.addChild(addr self.rearfoot)
  self.rearleg1.addChild(addr self.rearlegtip1)
  self.rearlegtip1.addChild(addr self.rearfoot1)

func wrapDegrees(angle: float32): float32 =
  result = angle
  if not (result < 180'f32):
    result = result + -360'f32
  if result < -180'f32:
    result = result + 360'f32

proc render(self: EnderDragonModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "enderdragonmodel_render".} =
  template makeFullBlock(bits: uint32): float32 = cast[float32](bits)
  let dragon = EnderDragon(entity)
  var stack = MatrixStack.World.push()
  let flapOld = dragon.oFlapTime
  var flap = (dragon.flapTime - flapOld) * self.unk30 + flapOld
  flap = flap + flap
  let pi = Math.PI
  let phase = pi * flap
  self.jaw.rot.x = (sin(phase) + 1'f32) * makeFullBlock(0x3e4ccccd'u32)
  let wave = sin(-1'f32 + phase)
  let bounce = (wave + 3'f32) * (1'f32 + wave)
  block:
    let m = stack.deref()
    let lift = makeFullBlock(0x3d4ccccd'u32) * bounce + -2'f32
    for i in 0 .. 3:
      m.m[12 + i] = (lift * m.m[4 + i] + m.m[12 + i]) + m.m[8 + i] * -3'f32
  glmRotate(stack.deref()[], makeFullBlock(0x3dcccccd'u32) * bounce, 1, 0, 0)
  var first = dragon.getLatencyPos(6'i32, self.unk30)
  let ahead = dragon.getLatencyPos(5'i32, self.unk30)
  let behind = dragon.getLatencyPos(10'i32, self.unk30)
  let roll = wrapDegrees((ahead[0] - behind[0]) mod 360'f32)
  let centre = dragon.getLatencyPos(5'i32, self.unk30)
  let yawBase = wrapDegrees((0.5'f32 * roll + centre[0]) mod 360'f32)
  let degrad = Math.DEGRAD
  let yawScale = 1.5'f32 * degrad
  let rollScale = -1.5'f32 * degrad
  let segmentPhase = makeFullBlock(0x3ee66666'u32)
  var x = 0'f32
  var y = 20'f32
  var z = -12'f32
  for i in 0'i32 .. 4'i32:
    let pos = dragon.getLatencyPos(5'i32 - i, self.unk30)
    self.neck.rot.y = wrapDegrees((pos[0] - first[0]) mod 360'f32) * yawScale
    let offset = dragon.getHeadPartYOffset(i, first, pos)
    let sway = cos(float32(i) * segmentPhase + phase)
    let pitch = offset * 7.5'f32 * degrad + sway * makeFullBlock(0x3e19999a'u32)
    self.neck.rot.x = pitch
    self.neck.rot.z = wrapDegrees((pos[0] - yawBase) mod 360'f32) * rollScale
    self.neck.pos.x = x
    self.neck.pos.y = y
    self.neck.pos.z = z
    let rise = sin(pitch) * 10'f32
    let yaw = self.neck.rot.y
    let forward = cos(yaw) * 10'f32
    let cosPitch = cos(pitch)
    let side = cosPitch * 10'f32 * sin(yaw)
    self.neck.render(self, scale, false)
    y = rise + y
    z = z - forward * cosPitch
    x = x - side
  self.head.pos.x = x
  self.head.pos.y = y
  self.head.pos.z = z
  var last = dragon.getLatencyPos(0'i32, self.unk30)
  self.head.rot.y = wrapDegrees((last[0] - first[0]) mod 360'f32) * degrad
  let headOffset = dragon.getHeadPartYOffset(6'i32, first, last)
  self.head.rot.x = wrapDegrees(headOffset mod 360'f32) * 7.5'f32 * degrad
  self.head.rot.z = -(wrapDegrees((last[0] - yawBase) mod 360'f32) * degrad)
  self.head.render(self, scale, false)

  var fresh = MatrixStack.World.push()
  stack.assign(fresh)
  destruct(fresh)
  block:
    let m = stack.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] + m.m[4 + i]
  glmRotate(stack.deref()[], roll * -1.5'f32, 0, 0, 1)
  block:
    let m = stack.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - m.m[4 + i]
  self.body.rot.z = 0'f32
  self.body.render(self, scale, false)
  let flapPi = flap * pi
  let wingX = cos(flapPi) * makeFullBlock(0xbe4ccccd'u32) + 0.125'f32
  self.wing.rot.x = wingX
  self.wing.rot.y = 0.25'f32
  let wingZ = (0.125'f32 + sin(flapPi)) * makeFullBlock(0x3f4ccccd'u32)
  self.wing.rot.z = wingZ
  let tip = sin(2'f32 + flapPi) + 0.5'f32
  self.wingtip.rot.z = -0.75'f32 * tip
  let legs = bounce * makeFullBlock(0x3ba3d70b'u32)
  let rear = 1'f32 + legs
  self.rearleg.rot.x = rear
  let rearTip = 0.5'f32 + legs
  self.rearlegtip.rot.x = rearTip
  let foot = 0.75'f32 + legs
  self.rearfoot.rot.x = foot
  let front = makeFullBlock(0x3fa66666'u32) + legs
  self.frontleg.rot.x = front
  let frontTip = -0.5'f32 - legs
  self.frontlegtip.rot.x = frontTip
  self.frontfoot.rot.x = foot
  self.wing.render(self, scale, false)
  self.frontleg.render(self, scale, false)
  self.rearleg.render(self, scale, false)
  self.wing1.rot.x = wingX
  self.wing1.rot.y = 0.25'f32
  self.wing1.rot.z = pi - wingZ
  self.wingtip1.rot.z = tip * 0.75'f32
  self.rearleg1.rot.x = rear
  self.rearlegtip1.rot.x = rearTip
  self.rearfoot1.rot.x = foot
  self.frontleg1.rot.x = front
  self.frontlegtip1.rot.x = frontTip
  self.frontfoot1.rot.x = foot
  self.wing1.render(self, scale, false)
  self.frontleg1.render(self, scale, false)
  self.rearleg1.render(self, scale, false)
  first = dragon.getLatencyPos(11'i32, self.unk30)
  let tailScale = 7.5'f32 * degrad
  x = 0'f32
  y = 10'f32
  z = 60'f32
  var droop = 0'f32
  for i in 0'i32 .. 11'i32:
    last = dragon.getLatencyPos(12'i32 + i, self.unk30)
    droop = droop + sin(float32(i) * segmentPhase + flapPi) * makeFullBlock(0x3d4ccccd'u32)
    let yaw = (wrapDegrees((last[0] - first[0]) mod 360'f32) * 1.5'f32 + 180'f32) * degrad
    self.neck.rot.y = yaw
    let pitch = (last[1] - first[1]) * tailScale + droop
    self.neck.rot.x = pitch
    self.neck.rot.z = wrapDegrees((last[0] - yawBase) mod 360'f32) * yawScale
    self.neck.pos.x = x
    self.neck.pos.y = y
    self.neck.pos.z = z
    self.neck.render(self, scale, false)
    let reach = cos(pitch) * 10'f32
    x = x - sin(yaw) * reach
    z = z - reach * cos(yaw)
    y = sin(pitch) * 10'f32 + y
  destruct(stack)

proc setupAnim(self: EnderDragonModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "enderdragonmodel_setupAnim".} =
  discard

proc prepareMobModel(self: EnderDragonModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "enderdragonmodel_prepareMobModel".} =
  self.unk30 = a

proc destruct(self: EnderDragonModel) {.impl: "enderdragonmodel_destruct".} =
  destruct(self.wingtip1)
  destruct(self.wingtip)
  destruct(self.wing1)
  destruct(self.wing)
  destruct(self.frontfoot1)
  destruct(self.frontfoot)
  destruct(self.rearfoot1)
  destruct(self.rearfoot)
  destruct(self.frontlegtip1)
  destruct(self.frontlegtip)
  destruct(self.rearlegtip1)
  destruct(self.rearlegtip)
  destruct(self.frontleg1)
  destruct(self.frontleg)
  destruct(self.rearleg1)
  destruct(self.rearleg)
  destruct(self.body)
  destruct(self.jaw)
  destruct(self.neck)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
