import api
import gfxmodelstypes
import gamemath

proc construct(self: HorseModel, geometry: GeometryPtr) {.impl: "horsemodel_construct".} =
  construct(Model(self))
  construct(self.head, 0, 0, 64, 32)
  construct(self.uMouth, 0, 0, 64, 32)
  construct(self.lMouth, 0, 0, 64, 32)
  construct(self.ear1, 0, 0, 64, 32)
  construct(self.ear2, 0, 0, 64, 32)
  construct(self.muleEarL, 0, 0, 64, 32)
  construct(self.muleEarR, 0, 0, 64, 32)
  construct(self.neck, 0, 0, 64, 32)
  construct(self.headSaddle, 0, 0, 64, 32)
  construct(self.mane, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.tailA, 0, 0, 64, 32)
  construct(self.tailB, 0, 0, 64, 32)
  construct(self.tailC, 0, 0, 64, 32)
  construct(self.leg1A, 0, 0, 64, 32)
  construct(self.leg1B, 0, 0, 64, 32)
  construct(self.leg1C, 0, 0, 64, 32)
  construct(self.leg2A, 0, 0, 64, 32)
  construct(self.leg2B, 0, 0, 64, 32)
  construct(self.leg2C, 0, 0, 64, 32)
  construct(self.leg3A, 0, 0, 64, 32)
  construct(self.leg3B, 0, 0, 64, 32)
  construct(self.leg3C, 0, 0, 64, 32)
  construct(self.leg4A, 0, 0, 64, 32)
  construct(self.leg4B, 0, 0, 64, 32)
  construct(self.leg4C, 0, 0, 64, 32)
  construct(self.bag1, 0, 0, 64, 32)
  construct(self.bag2, 0, 0, 64, 32)
  construct(self.saddle, 0, 0, 64, 32)
  construct(self.saddleB, 0, 0, 64, 32)
  construct(self.saddleC, 0, 0, 64, 32)
  construct(self.saddleL, 0, 0, 64, 32)
  construct(self.saddleL2, 0, 0, 64, 32)
  construct(self.saddleR, 0, 0, 64, 32)
  construct(self.saddleR2, 0, 0, 64, 32)
  construct(self.saddleMouthL, 0, 0, 64, 32)
  construct(self.saddleMouthR, 0, 0, 64, 32)
  construct(self.saddleMouthLine, 0, 0, 64, 32)
  construct(self.saddleMouthLineR, 0, 0, 64, 32)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "horse")
  self.horseLeatherArmorMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "horse_leather_armor")
  self.horseSaddleMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "horse_saddle")
  self.horseHairMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "horse_hair")
  self.registerParts(self.body)
  self.registerParts(self.tailA)
  self.registerParts(self.tailB)
  self.registerParts(self.tailC)
  self.registerParts(self.leg1A)
  self.registerParts(self.leg1B)
  self.registerParts(self.leg1C)
  self.registerParts(self.leg2A)
  self.registerParts(self.leg2B)
  self.registerParts(self.leg2C)
  self.registerParts(self.leg3A)
  self.registerParts(self.leg3B)
  self.registerParts(self.leg3C)
  self.registerParts(self.leg4A)
  self.registerParts(self.leg4B)
  self.registerParts(self.leg4C)
  self.registerParts(self.head)
  self.registerParts(self.uMouth)
  self.registerParts(self.lMouth)
  self.registerParts(self.ear1)
  self.registerParts(self.ear2)
  self.registerParts(self.muleEarL)
  self.registerParts(self.muleEarR)
  self.registerParts(self.neck)
  self.registerParts(self.bag1)
  self.registerParts(self.bag2)
  self.registerParts(self.saddle)
  self.registerParts(self.saddleB)
  self.registerParts(self.saddleC)
  self.registerParts(self.saddleL2)
  self.registerParts(self.saddleL)
  self.registerParts(self.saddleR2)
  self.registerParts(self.saddleR)
  self.registerParts(self.saddleMouthL)
  self.registerParts(self.saddleMouthR)
  self.registerParts(self.saddleMouthLine)
  self.registerParts(self.saddleMouthLineR)
  self.registerParts(self.mane)
  self.registerParts(self.headSaddle)
  self.activeMaterial = addr self.defaultMaterial
  discard self.body.load(geometry, "Body", nil)
  discard self.tailA.load(geometry, "TailA", nil)
  discard self.tailB.load(geometry, "TailB", nil)
  discard self.tailC.load(geometry, "TailC", nil)
  discard self.leg1A.load(geometry, "Leg1A", nil)
  discard self.leg1B.load(geometry, "Leg1B", nil)
  discard self.leg1C.load(geometry, "Leg1C", nil)
  discard self.leg2A.load(geometry, "Leg2A", nil)
  discard self.leg2B.load(geometry, "Leg2B", nil)
  discard self.leg2C.load(geometry, "Leg2C", nil)
  discard self.leg3A.load(geometry, "Leg3A", nil)
  discard self.leg3B.load(geometry, "Leg3B", nil)
  discard self.leg3C.load(geometry, "Leg3C", nil)
  discard self.leg4A.load(geometry, "Leg4A", nil)
  discard self.leg4B.load(geometry, "Leg4B", nil)
  discard self.leg4C.load(geometry, "Leg4C", nil)
  discard self.head.load(geometry, "Head", nil)
  discard self.uMouth.load(geometry, "UMouth", addr self.head)
  discard self.lMouth.load(geometry, "LMouth", addr self.head)
  discard self.ear1.load(geometry, "Ear1", nil)
  discard self.ear2.load(geometry, "Ear2", nil)
  discard self.muleEarL.load(geometry, "MuleEarL", nil)
  discard self.muleEarR.load(geometry, "MuleEarR", nil)
  discard self.neck.load(geometry, "Neck", nil)
  discard self.bag1.load(geometry, "Bag1", nil)
  discard self.bag2.load(geometry, "Bag2", nil)
  discard self.saddle.load(geometry, "Saddle", nil)
  discard self.saddleB.load(geometry, "SaddleB", nil)
  discard self.saddleC.load(geometry, "SaddleC", nil)
  discard self.saddleL2.load(geometry, "SaddleL2", nil)
  discard self.saddleL.load(geometry, "SaddleL", nil)
  discard self.saddleR2.load(geometry, "SaddleR2", nil)
  discard self.saddleR.load(geometry, "SaddleR", nil)
  discard self.saddleMouthL.load(geometry, "SaddleMouthL", nil)
  discard self.saddleMouthR.load(geometry, "SaddleMouthR", nil)
  discard self.saddleMouthLine.load(geometry, "SaddleMouthLine", nil)
  discard self.saddleMouthLineR.load(geometry, "SaddleMouthLineR", nil)
  discard self.mane.load(geometry, "Mane", nil)
  discard self.headSaddle.load(geometry, "HeadSaddle", nil)
  self.headSaddle.material = addr self.horseSaddleMaterial
  self.saddleMouthL.material = addr self.horseSaddleMaterial
  self.saddleMouthR.material = addr self.horseSaddleMaterial
  self.saddleMouthLine.material = addr self.horseSaddleMaterial
  self.saddleMouthLineR.material = addr self.horseSaddleMaterial
  self.tailA.material = addr self.horseHairMaterial
  self.tailB.material = addr self.horseHairMaterial
  self.tailC.material = addr self.horseHairMaterial
  self.mane.material = addr self.horseHairMaterial
  self.leashOffset = Vec3(x: 0.0'f32, y: -0.5'f32, z: 0.3'f32)

proc render(self: HorseModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "horsemodel_render".} =
  let horseType = Horse(entity).getType()
  let eat = Horse(entity).getEatAnim(0.0'f32)
  var saddled = false
  var chested = false
  if not self.young:
    saddled = entity.hasSaddle()
    if not self.young:
      chested = entity.isChested()
  let ridden = entity.riders.len != 0 and not entity.riders[0].isNil
  var f9 = entity.entityData.getFloat(0x27)
  if saddled:
    self.headSaddle.render(self, scale, false)
    self.saddle.render(self, scale, false)
    self.saddleB.render(self, scale, false)
    self.saddleC.render(self, scale, false)
    self.saddleL.render(self, scale, false)
    self.saddleL2.render(self, scale, false)
    self.saddleR.render(self, scale, false)
    self.saddleR2.render(self, scale, false)
    self.saddleMouthL.render(self, scale, false)
    self.saddleMouthR.render(self, scale, false)
    if ridden:
      self.saddleMouthLine.render(self, scale, false)
      self.saddleMouthLineR.render(self, scale, false)
  var mref = MatrixStack.World.push()
  let saved = mref.deref()[]
  if self.young:
    var m = mref.deref()
    var f12 = (f9 * 0.5'f32 + 0.5'f32) / f9
    for i in 0 .. 3:
      m.m[4 + i] = f12 * m.m[4 + i]
    m = mref.deref()
    f12 = (1.0'f32 - f9) * -0.55'f32
    for i in 0 .. 3:
      m.m[12 + i] = f12 * m.m[4 + i] + m.m[12 + i]
  self.leg1A.render(self, scale, false)
  self.leg1B.render(self, scale, false)
  self.leg1C.render(self, scale, false)
  self.leg2A.render(self, scale, false)
  self.leg2B.render(self, scale, false)
  self.leg2C.render(self, scale, false)
  self.leg3A.render(self, scale, false)
  self.leg3B.render(self, scale, false)
  self.leg3C.render(self, scale, false)
  self.leg4A.render(self, scale, false)
  self.leg4B.render(self, scale, false)
  self.leg4C.render(self, scale, false)
  if self.young:
    mref.assign(saved)
    let m = mref.deref()
    let f12 = (1.0'f32 - f9) * -0.75'f32
    for i in 0 .. 3:
      m.m[12 + i] = f12 * m.m[4 + i] + m.m[12 + i]
  self.body.render(self, scale, false)
  self.tailA.render(self, scale, false)
  self.tailB.render(self, scale, false)
  self.tailC.render(self, scale, false)
  self.neck.render(self, scale, false)
  self.mane.render(self, scale, false)
  if self.young:
    mref.assign(saved)
    let m = mref.deref()
    let f12 = (f9 * f9 * 0.5'f32 + 0.5'f32) / f9
    matScale(m[], f12)
    var t0, t1, t2, t3: float32
    if not (eat > 0.0'f32):
      f9 = (1.0'f32 - f9) * -0.6'f32
      t0 = f9 * m.m[4] + m.m[12]
      t1 = f9 * m.m[5] + m.m[13]
      t2 = f9 * m.m[6] + m.m[14]
      t3 = f9 * m.m[7] + m.m[15]
    else:
      let f13 = eat * 0.15'f32 * (1.0'f32 - f9)
      f9 = (1.0'f32 - f9) * -0.6'f32
      t0 = f9 * m.m[4] + m.m[12] + f13 * m.m[8]
      t1 = f9 * m.m[5] + m.m[13] + f13 * m.m[9]
      t2 = f9 * m.m[6] + m.m[14] + f13 * m.m[10]
      t3 = f9 * m.m[7] + m.m[15] + f13 * m.m[11]
    m.m[12] = t0
    m.m[13] = t1
    m.m[14] = t2
    m.m[15] = t3
  if uint32(horseType - 1) < 2'u32:
    self.muleEarL.render(self, scale, false)
    self.muleEarR.render(self, scale, false)
  else:
    self.ear1.render(self, scale, false)
    self.ear2.render(self, scale, false)
  self.head.render(self, scale, false)
  mref.assign(saved)
  if chested:
    self.bag1.render(self, scale, false)
    self.bag2.render(self, scale, false)
  destruct(mref)

proc setRotation(self: HorseModel, part: ptr ModelPart, x: float32, y: float32, z: float32) {.impl: "horsemodel_setRotation".} =
  part.rot.x = x
  part.rot.y = y
  part.rot.z = z

proc rotlerp(self: HorseModel, a: float32, b: float32, t: float32): float32 {.impl: "horsemodel_rotlerp".} =
  var f = (b - a) mod 360.0'f32
  f = if f < 180.0'f32: f else: -360.0'f32 + f
  (if f < -180.0'f32: 360.0'f32 + f else: f) * t + a

proc prepareMobModel(self: HorseModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "horsemodel_prepareMobModel".} =
  template makeFullBlock(bits: uint32): float32 = cast[float32](bits)
  let bodyOld = mob.yBodyRotOld
  var bodyDelta = (mob.yBodyRot - bodyOld) mod 360'f32
  if not (bodyDelta < 180'f32):
    bodyDelta = bodyDelta + -360'f32
  if bodyDelta < -180'f32:
    bodyDelta = bodyDelta + 360'f32
  let headOld = mob.yHeadRotOld
  var headDelta = (mob.yHeadRot - headOld) mod 360'f32
  if not (headDelta < 180'f32):
    headDelta = -360'f32 + headDelta
  if headDelta < -180'f32:
    headDelta = 360'f32 + headDelta
  var headYaw = (headOld - bodyOld) + (headDelta - bodyDelta) * a
  var pitch = ((mob.rot.x - mob.rotPrev.x) * a + mob.rotPrev.x) * makeFullBlock(0x3c8efa35'u32)
  if not (headYaw < 20'f32):
    headYaw = 20'f32
  let fifth = makeFullBlock(0x3e4ccccd'u32)
  if not (fifth >= r):
    pitch = pitch + (mthTable(ftoi(time * fifth * Math.mSinScale + 16384'f32)) * r + r) * fifth
  if not (headYaw > -20'f32):
    headYaw = -20'f32
  let horse = Horse(mob)
  let eat = horse.getEatAnim(a)
  let stand = horse.getStandAnim(a)
  let sit = 1'f32 - stand
  let mouth = horse.getMouthAnim(a)
  let tailCounter = horse.tailCounter
  let saddled = mob.hasSaddle()
  let ridden = mob.riders.len != 0 and not mob.riders[0].isNil
  let age = float32(mob.tickCount) + a
  let sinScale = Math.mSinScale
  let rest = 1'f32 - (if eat > stand: eat else: stand)
  let degrad = Math.DEGRAD
  let headPitch = makeFullBlock(0x400ba051'u32) * eat + (degrad * 15'f32 + pitch) * stand + (makeFullBlock(0x3f060a92'u32) + pitch) * rest
  let walk = mthTable(ftoi((time * makeFullBlock(0x3f2a8c15'u32) + makeFullBlock(0x40490fdc'u32)) * sinScale + 16384'f32))
  self.head.rot.x = headPitch
  self.head.rot.y = (rest + stand) * (headYaw * makeFullBlock(0x3c8efa35'u32))
  let headY = (4'f32 * rest + 11'f32 * eat) + -6'f32 * stand
  let headZ = rest * -10'f32 + (eat * -10'f32 - stand)
  self.head.pos.y = headY
  self.head.pos.z = headZ
  let sit3 = 3'f32 * sit
  self.tailA.pos.y = stand * 9'f32 + sit3

  self.tailB.pos.z = 14'f32 * sit + 18'f32 * stand
  self.bag2.pos.y = 5.5'f32 * stand + sit3
  let stand15 = 15'f32 * stand
  self.bag2.pos.z = 10'f32 * sit + stand15
  self.body.rot.x = makeFullBlock(0xbf490fda'u32) * stand
  self.ear1.pos.y = headY
  self.ear2.pos.y = headY
  self.muleEarL.pos.y = headY
  self.muleEarR.pos.y = headY
  self.neck.pos.y = headY
  self.uMouth.pos.y = makeFullBlock(0x3ca3d70a'u32)
  self.lMouth.pos.y = 0'f32
  self.mane.pos.y = headY
  self.ear1.pos.z = headZ
  self.ear2.pos.z = headZ
  self.muleEarL.pos.z = headZ
  self.muleEarR.pos.z = headZ
  self.neck.pos.z = headZ
  self.uMouth.pos.z = makeFullBlock(0x3ca3d70a'u32) - mouth
  self.lMouth.pos.z = mouth
  self.mane.pos.z = headZ
  self.ear1.rot.x = headPitch
  self.ear2.rot.x = headPitch
  self.muleEarL.rot.x = headPitch
  self.muleEarR.rot.x = headPitch
  self.neck.rot.x = self.head.rot.x
  let pi = Math.PI
  self.uMouth.rot.x = makeFullBlock(0xbcf5c28f'u32) * mouth * pi
  self.lMouth.rot.x = mouth * makeFullBlock(0x3d4ccccd'u32) * pi
  let tailSwing = mthTable(ftoi((makeFullBlock(0x3f19999a'u32) * age + makeFullBlock(0x40490fdc'u32)) * sinScale + 16384'f32))
  let stand2 = -2'f32 * stand
  let hindY = 9'f32 * sit + stand2
  let hindZ = -8'f32 * sit + stand2
  let stride = makeFullBlock(0x3f4ccccd'u32) * r * walk
  self.mane.rot.x = self.head.rot.x
  let headRotY = self.head.rot.y
  self.ear1.rot.y = headRotY
  self.ear2.rot.y = headRotY
  self.muleEarL.rot.y = headRotY
  self.muleEarR.rot.y = headRotY
  self.neck.rot.y = headRotY
  self.uMouth.rot.y = 0'f32
  self.lMouth.rot.y = 0'f32
  self.mane.rot.y = headRotY
  let bagLeft = stride * fifth
  self.bag1.rot.x = bagLeft
  let bagRight = makeFullBlock(0xbe4ccccd'u32) * stride
  self.bag2.rot.x = bagRight
  let rear = -60'f32 * degrad
  let rearUp = tailSwing + rear
  let rearDown = rear - tailSwing
  let swingFifth = tailSwing * fifth
  var kneeUp = swingFifth + fifth
  if not (kneeUp > 0'f32):
    kneeUp = 0'f32
  kneeUp = kneeUp * pi
  var kneeDown = fifth - swingFifth
  if not (kneeDown > 0'f32):
    kneeDown = 0'f32
  kneeDown = kneeDown * pi
  let halfPi = pi * 0.5'f32
  let threeHalfPi = 1.5'f32 * pi
  let lean = stand15 * degrad
  let leanHalf = lean + halfPi
  let frontLeft = -0.5'f32 * r * walk
  let frontLeftSit = frontLeft * sit
  self.leg3A.pos.y = hindY
  self.leg3A.pos.z = hindZ
  self.leg4A.pos.y = hindY
  self.leg4A.pos.z = hindZ
  self.leg1B.pos.y = mthTable(ftoi((leanHalf + frontLeftSit) * sinScale)) * 7'f32 + self.leg1A.pos.y
  let leanThree = lean + threeHalfPi
  self.leg1B.pos.z = mthTable(ftoi((leanThree + frontLeftSit) * sinScale + 16384'f32)) * 7'f32 + self.leg1A.pos.z
  let frontRight = 0.5'f32 * r * walk
  let frontRightSit = frontRight * sit
  self.leg2B.pos.y = mthTable(ftoi((leanHalf + frontRightSit) * sinScale)) * 7'f32 + self.leg2A.pos.y
  self.leg2B.pos.z = mthTable(ftoi((leanThree + frontRightSit) * sinScale + 16384'f32)) * 7'f32 + self.leg2A.pos.z
  let strideSit = stride * sit
  let hindLeft = rearUp * stand + strideSit
  let hindRight = rearDown * stand - strideSit
  self.leg3B.pos.y = mthTable(ftoi((hindLeft + halfPi) * sinScale)) * 7'f32 + hindY
  self.leg3B.pos.z = mthTable(ftoi((hindLeft + threeHalfPi) * sinScale + 16384'f32)) * 7'f32 + hindZ
  self.leg4B.pos.y = mthTable(ftoi((halfPi + hindRight) * sinScale)) * 7'f32 + hindY
  let hindRightZ = 7'f32 * mthTable(ftoi((threeHalfPi + hindRight) * sinScale + 16384'f32)) + hindZ
  self.leg4B.pos.z = hindRightZ
  self.leg1A.rot.x = frontLeftSit + lean
  let standBend = -5'f32 * stand * degrad
  var frontRightUp = frontRight
  if not (frontRightUp > 0'f32):
    frontRightUp = 0'f32
  let leftShin = (frontLeft - frontRightUp) * sit + standBend
  self.leg1B.rot.x = leftShin
  self.leg1C.rot.x = leftShin
  self.leg2A.rot.x = frontRightSit + lean
  var frontLeftUp = frontLeft
  if not (frontLeftUp > 0'f32):
    frontLeftUp = 0'f32
  let rightShin = (frontRight - frontLeftUp) * sit + standBend
  self.leg2B.rot.x = rightShin
  self.leg2C.rot.x = rightShin
  self.leg3A.rot.x = hindLeft
  let hindLeftShin = (frontRightUp + stride) * sit + (kneeUp + hindLeft) * stand
  self.leg3B.rot.x = hindLeftShin
  self.leg3C.rot.x = hindLeftShin
  self.leg4A.rot.x = hindRight
  let hindRightShin = (frontLeftUp - stride) * sit + (kneeDown + hindRight) * stand
  self.leg4B.rot.x = hindRightShin
  self.leg4C.rot.x = hindRightShin
  self.leg1C.pos.y = self.leg1B.pos.y
  self.leg1C.pos.z = self.leg1B.pos.z
  self.leg2C.pos.y = self.leg2B.pos.y
  self.leg2C.pos.z = self.leg2B.pos.z
  self.leg3C.pos.y = self.leg3B.pos.y
  self.leg3C.pos.z = self.leg3B.pos.z
  self.leg4C.pos.y = self.leg4B.pos.y
  self.leg4C.pos.z = hindRightZ
  if saddled:
    let sit2 = sit + sit
    let saddleY = 0.5'f32 * stand + sit2
    self.saddle.pos.y = saddleY
    let saddleZ = stand * 11'f32 + sit2
    self.saddle.pos.z = saddleZ
    self.saddleB.pos.y = saddleY
    self.saddleC.pos.y = saddleY
    self.saddleL.pos.y = saddleY
    self.saddleR.pos.y = saddleY
    self.saddleL2.pos.y = saddleY
    self.saddleR2.pos.y = saddleY
    self.bag1.pos.y = self.bag2.pos.y
    self.saddleB.pos.z = saddleZ
    self.saddleC.pos.z = saddleZ
    self.saddleL.pos.z = saddleZ
    self.saddleR.pos.z = saddleZ
    self.saddleL2.pos.z = saddleZ
    self.saddleR2.pos.z = saddleZ
    self.bag1.pos.z = self.bag2.pos.z
    let bodyPitch = self.body.rot.x
    self.saddle.rot.x = bodyPitch
    self.saddleB.rot.x = bodyPitch
    self.saddleC.rot.x = bodyPitch
    let hy = self.head.pos.y
    self.saddleMouthLine.pos.y = hy
    self.saddleMouthLineR.pos.y = hy
    self.headSaddle.pos.y = hy
    self.saddleMouthL.pos.y = hy
    self.saddleMouthR.pos.y = hy
    let hz = self.head.pos.z
    self.saddleMouthLine.pos.z = hz
    self.saddleMouthLineR.pos.z = hz
    self.headSaddle.pos.z = hz
    self.saddleMouthL.pos.z = hz
    self.saddleMouthR.pos.z = hz
    self.saddleMouthLine.rot.x = pitch
    self.saddleMouthLineR.rot.x = pitch
    let hrx = self.head.rot.x
    self.headSaddle.rot.x = hrx
    self.saddleMouthL.rot.x = hrx
    self.saddleMouthR.rot.x = hrx
    let hry = self.head.rot.y
    self.headSaddle.rot.y = hry
    self.saddleMouthL.rot.y = hry
    self.saddleMouthLine.rot.y = hry
    self.saddleMouthR.rot.y = hry
    self.saddleMouthLineR.rot.y = hry
    if ridden:
      let down = makeFullBlock(0xbf860a92'u32)
      self.saddleL.rot.x = down
      self.saddleL2.rot.x = down
      self.saddleR.rot.x = down
      self.saddleR2.rot.x = down
      self.saddleL.rot.z = 0'f32
      self.saddleL2.rot.z = 0'f32
      self.saddleR.rot.z = 0'f32
      self.saddleR2.rot.z = 0'f32
    else:
      let third = stride * makeFullBlock(0x3eaaaaab'u32)
      self.saddleL.rot.x = third
      self.saddleL2.rot.x = third
      self.saddleR.rot.x = third
      self.saddleR2.rot.x = third
      self.saddleL.rot.z = bagLeft
      self.saddleL2.rot.z = bagLeft
      self.saddleR.rot.z = bagRight
      self.saddleR2.rot.z = bagRight
  var tailPitch = 0'f32
  var tailYaw = 0'f32
  if tailCounter != 0:
    tailYaw = mthTable(ftoi(age * makeFullBlock(0x3f333333'u32) * sinScale + 16384'f32))
    self.tailA.rot.y = tailYaw
  else:
    let droop = r * 1.5'f32 + makeFullBlock(0xbfa78a09'u32)
    if not (0'f32 < droop):
      tailPitch = droop
    self.tailA.rot.y = 0'f32
  self.tailB.rot.y = tailYaw
  self.tailC.rot.y = tailYaw
  self.tailB.pos.y = self.tailA.pos.y
  self.tailC.pos.y = self.tailA.pos.y
  self.tailB.pos.z = self.tailA.pos.z
  self.tailC.pos.z = self.tailA.pos.z
  self.tailA.rot.x = tailPitch
  self.tailB.rot.x = tailPitch
  self.tailC.rot.x = tailPitch + makeFullBlock(0xbe860aa6'u32)

proc destruct(self: HorseModel) {.impl: "horsemodel_destruct".} =
  destruct(self.saddleMouthLineR)
  destruct(self.saddleMouthLine)
  destruct(self.saddleMouthR)
  destruct(self.saddleMouthL)
  destruct(self.saddleR2)
  destruct(self.saddleR)
  destruct(self.saddleL2)
  destruct(self.saddleL)
  destruct(self.saddleC)
  destruct(self.saddleB)
  destruct(self.saddle)
  destruct(self.bag2)
  destruct(self.bag1)
  destruct(self.leg4C)
  destruct(self.leg4B)
  destruct(self.leg4A)
  destruct(self.leg3C)
  destruct(self.leg3B)
  destruct(self.leg3A)
  destruct(self.leg2C)
  destruct(self.leg2B)
  destruct(self.leg2A)
  destruct(self.leg1C)
  destruct(self.leg1B)
  destruct(self.leg1A)
  destruct(self.tailC)
  destruct(self.tailB)
  destruct(self.tailA)
  destruct(self.body)
  destruct(self.mane)
  destruct(self.headSaddle)
  destruct(self.neck)
  destruct(self.muleEarR)
  destruct(self.muleEarL)
  destruct(self.ear2)
  destruct(self.ear1)
  destruct(self.lMouth)
  destruct(self.uMouth)
  destruct(self.head)
  destruct(self.horseHairMaterial)
  destruct(self.horseSaddleMaterial)
  destruct(self.horseLeatherArmorMaterial)
  destruct(self.defaultMaterial)
  Model_destruct(self)
