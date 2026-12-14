import api
import gfxmodelstypes

proc construct(self: VillagerZombieModel, geometry: GeometryPtr) {.impl: "villagerzombiemodel_construct".} =
  construct(HumanoidModel(self), 0.0'f32, 0.0'f32, 64, 64)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "zombie_villager")
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.rightArm.load(geometry, "rightArm", nil)
  discard self.leftArm.load(geometry, "leftArm", nil)
  discard self.rightLeg.load(geometry, "rightLeg", nil)
  discard self.leftLeg.load(geometry, "leftLeg", nil)

proc setupAnim(self: VillagerZombieModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "villagerzombiemodel_setupAnim".} =
  HumanoidModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  let pi = Math.PI
  let ss = Math.mSinScale
  var f6 = 1.0'f32 - self.attackTime
  let f5 = mthTable(ftoi(self.attackTime * ss * pi))
  f6 = mthTable(ftoi((1.0'f32 - f6 * f6) * pi * ss))
  self.leftArm.rot.z = 0.0'f32
  self.rightArm.rot.z = 0.0'f32
  let f7 = 0.6'f32 * f5
  let f8 = 0.1'f32 - f7
  self.leftArm.rot.y = f7 - 0.1'f32
  self.rightArm.rot.y = f8
  let f5b = f5 * -1.2'f32 + pi * -0.5'f32 + f6 * 0.4'f32
  self.leftArm.rot.x = f5b
  self.rightArm.rot.x = f5b
  let s1 = mthTable(ftoi(0.09'f32 * bob * ss + 16384.0'f32))
  self.leftArm.rot.z = s1 * 0.05'f32 + 0.05'f32
  self.rightArm.rot.z = s1 * -0.05'f32 + -0.05'f32
  let s2 = mthTable(ftoi(bob * 0.067'f32 * ss))
  self.leftArm.rot.x = s2 * 0.05'f32 + f5b
  self.rightArm.rot.x = f5b - 0.05'f32 * s2
  self.leftLeg.rot.x = self.leftLeg.rot.x * 0.5'f32
  self.rightLeg.rot.x = 0.5'f32 * self.rightLeg.rot.x

proc destruct(self: VillagerZombieModel) {.impl: "villagerzombiemodel_destruct".} =
  destruct(self.defaultMaterial)
  HumanoidModel_destruct(self)
