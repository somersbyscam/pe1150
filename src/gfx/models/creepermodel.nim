import api
import gfxmodelstypes

proc construct(self: CreeperModel, geometry: GeometryPtr, a1: bool) {.impl: "creepermodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, if a1: "charged_creeper" else: "creeper")
  construct(self.head, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.leg0, 0, 0, 64, 32)
  construct(self.leg1, 0, 0, 64, 32)
  construct(self.leg2, 0, 0, 64, 32)
  construct(self.leg3, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.body)
  self.registerParts(self.leg0)
  self.registerParts(self.leg1)
  self.registerParts(self.leg2)
  self.registerParts(self.leg3)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.leg0.load(geometry, "leg0", nil)
  discard self.leg1.load(geometry, "leg1", nil)
  discard self.leg2.load(geometry, "leg2", nil)
  discard self.leg3.load(geometry, "leg3", nil)

proc render(self: CreeperModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "creepermodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  var mref = MatrixStack.World.push()
  if self.young:
    matScale(mref.deref()[], 0.5'f32)
    let m = mref.deref()
    let ty = 24.0'f32 * scale
    for i in 0 .. 3:
      m.m[12 + i] = ty * m.m[4 + i] + m.m[12 + i]
  self.head.render(self, scale, false)
  self.body.render(self, scale, false)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)
  self.leg2.render(self, scale, false)
  self.leg3.render(self, scale, false)
  destruct(mref)

proc setupAnim(self: CreeperModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "creepermodel_setupAnim".} =
  let c = 0.0055555557'f32
  let pi = Math.PI
  self.head.rot.y = yRot * c * pi
  self.head.rot.x = c * xRot * pi
  let v = r * 1.4'f32 * mthTable(ftoi(time * 0.6662'f32 * Math.mSinScale + 16384.0'f32))
  self.leg0.rot.x = v
  self.leg1.rot.x = -v
  self.leg2.rot.x = -v
  self.leg3.rot.x = v

proc destruct(self: CreeperModel) {.impl: "creepermodel_destruct".} =
  destruct(self.leg3)
  destruct(self.leg2)
  destruct(self.leg1)
  destruct(self.leg0)
  destruct(self.body)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
