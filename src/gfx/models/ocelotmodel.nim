import api
import gfxmodelstypes

proc construct(self: OcelotModel, geometry: GeometryPtr) {.impl: "ocelotmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "ocelot")
  construct(self.head, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.tail1, 0, 0, 64, 32)
  construct(self.tail2, 0, 0, 64, 32)
  construct(self.backLegL, 0, 0, 64, 32)
  construct(self.backLegR, 0, 0, 64, 32)
  construct(self.frontLegL, 0, 0, 64, 32)
  construct(self.frontLegR, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.body)
  self.registerParts(self.tail1)
  self.registerParts(self.tail2)
  self.registerParts(self.backLegL)
  self.registerParts(self.backLegR)
  self.registerParts(self.frontLegL)
  self.registerParts(self.frontLegR)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.tail1.load(geometry, "tail1", nil)
  discard self.tail2.load(geometry, "tail2", nil)
  discard self.backLegL.load(geometry, "backLegL", nil)
  discard self.backLegR.load(geometry, "backLegR", nil)
  discard self.frontLegL.load(geometry, "frontLegL", nil)
  discard self.frontLegR.load(geometry, "frontLegR", nil)
  self.leashOffset = Vec3(x: 0.0'f32, y: -1.0'f32, z: 0.4'f32)

proc render(self: OcelotModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "ocelotmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  if not self.young:
    self.head.render(self, scale, false)
  else:
    var mref = MatrixStack.World.push()
    matScale(mref.deref()[], 0.046875'f32 / scale)
    let m = mref.deref()
    let ty = -5.0'f32 * scale
    let tz = 4.0'f32 * scale
    for i in 0 .. 3:
      m.m[12 + i] = ty * m.m[4 + i] + m.m[12 + i] + tz * m.m[8 + i]
    self.head.render(self, scale, false)
    destruct(mref)
  self.body.render(self, scale, false)
  self.tail1.render(self, scale, false)
  self.tail2.render(self, scale, false)
  self.backLegL.render(self, scale, false)
  self.backLegR.render(self, scale, false)
  self.frontLegL.render(self, scale, false)
  self.frontLegR.render(self, scale, false)

proc setupAnim(self: OcelotModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "ocelotmodel_setupAnim".} =
  let k = 1.0'f32 / Math.RADDEG
  self.head.rot.x = xRot * k
  self.head.rot.y = k * yRot
  if self.state != 3:
    self.body.rot.x = 90.0'f32 / Math.RADDEG
    let ss = Math.mSinScale
    let f8 = 0.6662'f32 * time
    let u5 = ftoi(ss * f8 + 16384.0'f32)
    self.backLegL.rot.x = mthTable(u5) * r
    let pi = Math.PI
    var f7: float32
    if self.state == 2:
      let f9 = 0.3'f32 + f8
      self.backLegR.rot.x = mthTable(ftoi(ss * f9 + 16384.0'f32)) * r
      self.frontLegL.rot.x = mthTable(ftoi((f9 + pi) * ss + 16384.0'f32)) * r
      self.frontLegR.rot.x = mthTable(ftoi((f8 + pi) * ss + 16384.0'f32)) * r
      f7 = (r * 0.1'f32 * mthTable(ftoi(time * ss + 16384.0'f32)) + 0.55'f32) * pi
    else:
      let u4 = ftoi((f8 + pi) * ss + 16384.0'f32)
      self.backLegR.rot.x = mthTable(u4) * r
      self.frontLegL.rot.x = mthTable(u4) * r
      self.frontLegR.rot.x = mthTable(u5) * r
      let f8b = if self.state == 1: 0.25'f32 else: 0.15'f32
      f7 = r * f8b * pi * mthTable(ftoi(time * ss + 16384.0'f32)) + 0.55'f32 * pi
    self.tail2.rot.x = f7

proc prepareMobModel(self: OcelotModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "ocelotmodel_prepareMobModel".} =
  self.body.pos.y = 12.0'f32
  self.body.pos.z = -10.0'f32
  self.head.pos.y = 15.0'f32
  self.head.pos.z = -9.0'f32
  self.tail1.pos.y = 15.0'f32
  self.tail1.pos.z = 8.0'f32
  self.tail2.pos.y = 20.0'f32
  self.tail2.pos.z = 14.0'f32
  self.frontLegR.pos.y = 13.8'f32
  self.frontLegL.pos.y = 13.8'f32
  self.frontLegR.pos.z = -5.0'f32
  self.frontLegL.pos.z = -5.0'f32
  self.backLegR.pos.y = 18.0'f32
  self.backLegL.pos.y = 18.0'f32
  self.backLegR.pos.z = 5.0'f32
  self.backLegL.pos.z = 5.0'f32
  self.tail1.rot.x = 0.9'f32
  var f2 = 1.0'f32
  if not mob.isSneaking():
    if not mob.isSprinting():
      if not mob.isSitting():
        self.state = 1
      else:
        f2 = Math.PI
        self.body.rot.x = 0.25'f32 * f2
        self.body.pos.y = self.body.pos.y + -4.0'f32
        self.body.pos.z = self.body.pos.z + 5.0'f32
        self.head.pos.y = self.head.pos.y + -3.3'f32
        self.head.pos.z = self.head.pos.z + 1.0'f32
        self.tail1.pos.y = self.tail1.pos.y + 8.0'f32
        self.tail1.pos.z = self.tail1.pos.z + -2.0'f32
        self.tail2.pos.y = self.tail2.pos.y + 2.0'f32
        self.tail2.pos.z = self.tail2.pos.z + -0.8'f32
        self.tail1.rot.x = 0.55'f32 * f2
        self.tail2.rot.x = 0.85'f32 * f2
        let f3 = -0.05'f32 * f2
        self.frontLegR.rot.x = f3
        self.frontLegL.rot.x = f3
        self.frontLegR.pos.y = 15.8'f32
        self.frontLegL.pos.y = 15.8'f32
        self.frontLegR.pos.z = -7.0'f32
        self.frontLegL.pos.z = -7.0'f32
        f2 = f2 * -0.5'f32
        self.backLegR.rot.x = f2
        self.backLegL.rot.x = f2
        self.backLegR.pos.y = 21.0'f32
        self.backLegL.pos.y = 21.0'f32
        self.backLegR.pos.z = 1.0'f32
        self.backLegL.pos.z = 1.0'f32
        self.state = 3
    else:
      self.tail2.pos.y = self.tail1.pos.y
      self.tail2.pos.z = self.tail2.pos.z + 2.0'f32
      f2 = Math.PI * 0.5'f32
      self.tail1.rot.x = f2
      self.tail2.rot.x = f2
      self.state = 2
  else:
    self.body.pos.y = self.body.pos.y + 1.0'f32
    let f3 = 2.0'f32
    self.head.pos.y = self.head.pos.y + 2.0'f32
    self.tail1.pos.y = f2 + self.tail1.pos.y
    self.tail2.pos.y = self.tail2.pos.y + -4.0'f32
    self.tail2.pos.z = f3 + self.tail2.pos.z
    f2 = Math.PI * 0.5'f32
    self.tail1.rot.x = f2
    self.tail2.rot.x = f2
    self.state = 0

proc destruct(self: OcelotModel) {.impl: "ocelotmodel_destruct".} =
  destruct(self.frontLegR)
  destruct(self.frontLegL)
  destruct(self.backLegR)
  destruct(self.backLegL)
  destruct(self.tail2)
  destruct(self.tail1)
  destruct(self.body)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
