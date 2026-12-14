import api
import gfxmodelstypes

proc construct(self: VindicationIllagerModel, geometry: GeometryPtr) {.impl: "vindicationillagermodel_construct".} =
  construct(HumanoidModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "vindicator")
  construct(self.arms, 0, 0, 64, 32)
  construct(self.nose, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.nose.load(geometry, "nose", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.arms.load(geometry, "arms", nil)
  discard self.rightLeg.load(geometry, "leg0", nil)
  discard self.leftLeg.load(geometry, "leg1", nil)
  discard self.rightArm.load(geometry, "rightarm", nil)
  discard self.leftArm.load(geometry, "leftarm", nil)
  self.head.addChild(addr self.nose)
  self.registerParts(self.nose)
  self.registerParts(self.arms)

proc render(self: VindicationIllagerModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "vindicationillagermodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.head.render(self, scale, false)
  self.body.render(self, scale, false)
  self.rightLeg.render(self, scale, false)
  self.leftLeg.render(self, scale, false)
  if not entity.isAngry():
    self.arms.render(self, scale, false)
  else:
    self.rightArm.render(self, scale, false)
    self.leftArm.render(self, scale, false)

proc setupAnim(self: VindicationIllagerModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "vindicationillagermodel_setupAnim".} =
  let degrad = Math.DEGRAD
  self.head.rot.y = yRot * degrad
  self.head.rot.x = degrad * xRot
  self.arms.pos.y = 3.0'f32
  self.arms.pos.z = -1.0'f32
  self.arms.rot.x = -0.75'f32
  let ss = Math.mSinScale
  var f10 = time * 0.6662'f32
  var f8 = r * 0.7'f32
  self.rightLeg.rot.x = mthTable(ftoi(ss * f10 + 16384.0'f32)) * f8
  var pi = Math.PI
  self.leftLeg.rot.x = f8 * mthTable(ftoi((f10 + pi) * ss + 16384.0'f32))
  self.rightLeg.rot.y = 0.0'f32
  self.leftLeg.rot.y = 0.0'f32
  f10 = 1.0'f32 - self.attackTime
  f8 = mthTable(ftoi(self.attackTime * ss * pi))
  f10 = mthTable(ftoi((1.0'f32 - f10 * f10) * pi * ss))
  self.rightArm.rot.z = 0.0'f32
  self.leftArm.rot.z = 0.0'f32
  let f2 = 0.05'f32
  self.rightArm.rot.y = pi * 0.05'f32
  let f3 = -0.05'f32
  self.leftArm.rot.y = pi * -0.05'f32
  let idx = ftoi(0.09'f32 * bob * ss + 16384.0'f32)
  var f6 = mthTable(idx) * 0.15'f32 + pi * -0.6'f32
  let f9a = 0.19'f32 * bob
  self.rightArm.rot.x = f6
  let f7 = mthTable(ftoi(f9a * ss + 16384.0'f32)) * 0.5'f32
  let f9 = f8 * 1.2'f32
  f10 = f10 * -0.4'f32
  f6 = 2.2'f32 * f8 + f6 + f10
  self.rightArm.rot.x = f6
  f10 = f9 + f7 + f10
  self.leftArm.rot.x = f10
  self.rightArm.rot.z = mthTable(idx) * f2 + f2
  self.leftArm.rot.z = mthTable(idx) * f3 + f3
  let idx2 = ftoi(bob * 0.067'f32 * ss)
  self.rightArm.rot.x = mthTable(idx2) * f2 + f6
  self.leftArm.rot.x = f10 - f2 * mthTable(idx2)

proc destruct(self: VindicationIllagerModel) {.impl: "vindicationillagermodel_destruct".} =
  destruct(self.nose)
  destruct(self.arms)
  destruct(self.defaultMaterial)
  HumanoidModel_destruct(self)
