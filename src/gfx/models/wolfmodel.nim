import api
import gfxmodelstypes

proc construct(self: WolfModel, geometry: GeometryPtr) {.impl: "wolfmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "wolf")
  construct(self.head, 0, 0, 64, 32)
  construct(self.upperBody, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.leg0, 0, 0, 64, 32)
  construct(self.leg1, 0, 0, 64, 32)
  construct(self.leg2, 0, 0, 64, 32)
  construct(self.leg3, 0, 0, 64, 32)
  construct(self.tail, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.upperBody)
  self.registerParts(self.body)
  self.registerParts(self.leg0)
  self.registerParts(self.leg1)
  self.registerParts(self.leg2)
  self.registerParts(self.leg3)
  self.registerParts(self.tail)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.upperBody.load(geometry, "upperBody", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.leg0.load(geometry, "leg0", nil)
  discard self.leg1.load(geometry, "leg1", nil)
  discard self.leg2.load(geometry, "leg2", nil)
  discard self.leg3.load(geometry, "leg3", nil)
  discard self.tail.load(geometry, "tail", nil)
  self.leashOffset = Vec3(x: 0.0'f32, y: -1.0'f32, z: 0.3'f32)

proc render(self: WolfModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "wolfmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  if not self.young:
    self.head.render(self, scale, false)
  else:
    var mref = MatrixStack.World.push()
    let m = mref.deref()
    let ty = -9.0'f32 * scale
    let tz = scale + scale
    for i in 0 .. 3:
      m.m[12 + i] = ty * m.m[4 + i] + m.m[12 + i] + tz * m.m[8 + i]
    matScale(mref.deref()[], 0.05'f32 / scale)
    self.head.render(self, scale, false)
    destruct(mref)
  self.body.render(self, scale, false)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)
  self.leg2.render(self, scale, false)
  self.leg3.render(self, scale, false)
  self.tail.render(self, scale, false)
  self.upperBody.render(self, scale, false)

proc setupAnim(self: WolfModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "wolfmodel_setupAnim".} =
  let c = 0.0055555557'f32
  let pi = Math.PI
  self.head.rot.x = xRot * c * pi
  self.head.rot.y = c * yRot * pi
  self.tail.rot.x = bob

proc prepareMobModel(self: WolfModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "wolfmodel_prepareMobModel".} =
  var f8 = 0.0'f32
  if not mob.isAngry():
    f8 = 1.4'f32 * r * mthTable(ftoi(0.6662'f32 * time * Math.mSinScale + 16384.0'f32))
  self.tail.rot.y = f8
  let pi = Math.PI
  if not mob.isSitting():
    self.body.setPos(Vec3(x: 0.0'f32, y: 14.0'f32, z: 2.0'f32))
    self.body.rot.x = 0.5'f32 * pi
    self.upperBody.setPos(Vec3(x: -1.0'f32, y: 14.0'f32, z: -3.0'f32))
    self.upperBody.rot.x = self.body.rot.x
    self.tail.setPos(Vec3(x: -1.0'f32, y: 12.0'f32, z: 8.0'f32))
    self.leg0.setPos(Vec3(x: -2.5'f32, y: 16.0'f32, z: 7.0'f32))
    self.leg1.setPos(Vec3(x: 0.5'f32, y: 16.0'f32, z: 7.0'f32))
    self.leg2.setPos(Vec3(x: -2.5'f32, y: 16.0'f32, z: -4.0'f32))
    self.leg3.setPos(Vec3(x: 0.5'f32, y: 16.0'f32, z: -4.0'f32))
    let f11 = time * 0.6662'f32
    let f9 = Math.mSinScale
    let u4 = ftoi(f9 * f11 + 16384.0'f32)
    let f10 = r * 1.4'f32
    self.leg0.rot.x = mthTable(u4) * f10
    let u5 = ftoi((f11 + pi) * f9 + 16384.0'f32)
    self.leg1.rot.x = mthTable(u5) * f10
    self.leg2.rot.x = mthTable(u5) * f10
    self.leg3.rot.x = f10 * mthTable(u4)
  else:
    self.upperBody.setPos(Vec3(x: -1.0'f32, y: 16.0'f32, z: -3.0'f32))
    self.upperBody.rot.x = 0.4'f32 * pi
    self.upperBody.rot.y = 0.0'f32
    self.body.setPos(Vec3(x: 0.0'f32, y: 18.0'f32, z: 0.0'f32))
    self.body.rot.x = 0.25'f32 * pi
    self.tail.setPos(Vec3(x: -1.0'f32, y: 21.0'f32, z: 6.0'f32))
    self.leg0.setPos(Vec3(x: -2.5'f32, y: 22.0'f32, z: 2.0'f32))
    let f9 = 1.5'f32 * pi
    self.leg0.rot.x = f9
    self.leg1.setPos(Vec3(x: 0.5'f32, y: 22.0'f32, z: 2.0'f32))
    self.leg1.rot.x = f9
    let f8b = pi * 1.85'f32
    self.leg2.rot.x = f8b
    self.leg2.setPos(Vec3(x: -2.49'f32, y: 17.0'f32, z: -4.0'f32))
    self.leg3.rot.x = f8b
    self.leg3.setPos(Vec3(x: 0.51'f32, y: 17.0'f32, z: -4.0'f32))
  let headRoll = Wolf(mob).getHeadRollAngle(a)
  let bodyRoll0 = Wolf(mob).getBodyRollAngle(a, 0.0'f32)
  self.head.rot.z = bodyRoll0 + headRoll
  self.upperBody.rot.z = Wolf(mob).getBodyRollAngle(a, -0.08'f32)
  self.body.rot.z = Wolf(mob).getBodyRollAngle(a, -0.16'f32)
  self.tail.rot.z = Wolf(mob).getBodyRollAngle(a, -0.2'f32)

proc destruct(self: WolfModel) {.impl: "wolfmodel_destruct".} =
  destruct(self.tail)
  destruct(self.leg3)
  destruct(self.leg2)
  destruct(self.leg1)
  destruct(self.leg0)
  destruct(self.body)
  destruct(self.upperBody)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
