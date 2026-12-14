import api
import gfxmodelstypes

proc construct(self: ChickenModel, geometry: GeometryPtr) {.impl: "chickenmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "chicken")
  self.chickenLegsMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "chicken_legs")
  construct(self.head, 0, 0, 64, 32)
  construct(self.unk124, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.leg0, 0, 0, 64, 32)
  construct(self.leg1, 0, 0, 64, 32)
  construct(self.wing0, 0, 0, 64, 32)
  construct(self.wing1, 0, 0, 64, 32)
  construct(self.beak, 0, 0, 64, 32)
  construct(self.comb, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.beak)
  self.registerParts(self.comb)
  self.registerParts(self.body)
  self.registerParts(self.leg0)
  self.registerParts(self.leg1)
  self.registerParts(self.wing0)
  self.registerParts(self.wing1)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.beak.load(geometry, "beak", nil)
  discard self.comb.load(geometry, "comb", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.leg0.load(geometry, "leg0", nil)
  discard self.leg1.load(geometry, "leg1", nil)
  discard self.wing0.load(geometry, "wing0", nil)
  discard self.wing1.load(geometry, "wing1", nil)
  self.leg0.material = addr self.chickenLegsMaterial
  self.leg1.material = addr self.chickenLegsMaterial
  self.leashOffset = Vec3(x: 0.0'f32, y: -0.8'f32, z: 0.24'f32)

proc render(self: ChickenModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "chickenmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  if not self.young:
    self.head.render(self, scale, false)
    self.beak.render(self, scale, false)
    self.comb.render(self, scale, false)
  else:
    var mref = MatrixStack.World.push()
    matScale(mref.deref()[], 0.0625'f32 / scale)
    let m = mref.deref()
    let ty = -7.0'f32 * scale
    let tz = scale + scale
    for i in 0 .. 3:
      m.m[12 + i] = ty * m.m[4 + i] + m.m[12 + i] + tz * m.m[8 + i]
    self.head.render(self, scale, false)
    self.beak.render(self, scale, false)
    self.comb.render(self, scale, false)
    destruct(mref)
  self.body.render(self, scale, false)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)
  self.wing0.render(self, scale, false)
  self.wing1.render(self, scale, false)

proc setupAnim(self: ChickenModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "chickenmodel_setupAnim".} =
  let k = 1.0'f32 / Math.RADDEG
  let a = xRot * k
  self.head.rot.x = a
  let b = yRot * k
  self.head.rot.y = b
  self.beak.rot.x = a
  self.beak.rot.y = b
  self.comb.rot.x = a
  self.comb.rot.y = b
  self.body.rot.x = k * 90.0'f32
  let v = r * 1.4'f32 * mthTable(ftoi(time * 0.6662'f32 * Math.mSinScale + 16384.0'f32))
  self.leg0.rot.x = v
  self.leg1.rot.x = -v
  self.wing0.rot.z = bob
  self.wing1.rot.z = -bob

proc destruct(self: ChickenModel) {.impl: "chickenmodel_destruct".} =
  destruct(self.comb)
  destruct(self.beak)
  destruct(self.wing1)
  destruct(self.wing0)
  destruct(self.leg1)
  destruct(self.leg0)
  destruct(self.body)
  destruct(self.unk124)
  destruct(self.head)
  destruct(self.chickenLegsMaterial)
  destruct(self.defaultMaterial)
  Model_destruct(self)
