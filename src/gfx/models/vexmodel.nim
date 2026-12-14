import api
import gfxmodelstypes

proc construct(self: VexModel, geometry: GeometryPtr) {.impl: "vexmodel_construct".} =
  construct(HumanoidModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "vex")
  construct(self.leftwing, 0, 0, 64, 32)
  construct(self.rightwing, 0, 0, 64, 32)
  self.registerParts(self.rightwing)
  self.registerParts(self.leftwing)
  self.activeMaterial = addr self.defaultMaterial
  self.leftLeg.visible = false
  discard self.head.load(geometry, "head", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.rightArm.load(geometry, "rightarm", nil)
  discard self.leftArm.load(geometry, "leftarm", nil)
  discard self.rightLeg.load(geometry, "leg0", nil)
  discard self.leftwing.load(geometry, "leftwing", nil)
  discard self.rightwing.load(geometry, "rightwing", nil)

proc render(self: VexModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "vexmodel_render".} =
  self.setupAnim(entity, time, r, bob, yRot, xRot, scale)
  HumanoidModel_render(self, entity, time, r, bob, yRot, xRot, scale)
  self.rightwing.render(self, scale, false)
  self.leftwing.render(self, scale, false)

proc setupAnim(self: VexModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "vexmodel_setupAnim".} =
  discard

proc setupAnim(self: VexModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "vexmodel_setupAnimV2".} =
  HumanoidModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  let flag = entity.getStatusFlag(EntityFlags(0x29))
  let pi = Math.PI
  if flag:
    self.rightArm.rot.x = 1.2'f32 * pi
  self.rightLeg.rot.x = 0.2'f32 * pi + self.rightLeg.rot.x
  self.rightwing.pos.z = 2.0'f32
  self.leftwing.pos.z = 2.0'f32
  self.rightwing.pos.y = 1.0'f32
  self.leftwing.pos.y = 1.0'f32
  let f1 = 0.15'f32
  let f4 = (mthTable(ftoi(bob * 0.8'f32 * Math.mSinScale + 16384.0'f32)) * 0.05'f32 + 0.15'f32) * pi
  self.rightwing.rot.y = f4
  self.leftwing.rot.y = -f4
  self.leftwing.rot.z = -0.15'f32 * pi
  let f3 = pi * f1
  self.leftwing.rot.x = f3
  self.rightwing.rot.x = f3
  self.rightwing.rot.z = f3

proc destruct(self: VexModel) {.impl: "vexmodel_destruct".} =
  destruct(self.rightwing)
  destruct(self.leftwing)
  destruct(self.defaultMaterial)
  HumanoidModel_destruct(self)
