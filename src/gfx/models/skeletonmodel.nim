import api
import gfxmodelstypes

proc construct(self: SkeletonModel, geometry: GeometryPtr, a1: bool) {.impl: "skeletonmodel_construct".} =
  construct(ZombieModel(self), geometry)
  self.skeletonMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, if a1: "armor" else: "skeleton")
  self.activeMaterial = addr self.defaultMaterial

proc destruct(self: SkeletonModel) {.impl: "skeletonmodel_destruct".} =
  destruct(self.skeletonMaterial)
  ZombieModel_destruct(self)

proc setupAnim(self: SkeletonModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "skeletonmodel_setupAnim".} =
  HumanoidModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  let pi = Math.PI
  let ss = Math.mSinScale
  var f3 = 1.0'f32 - self.attackTime
  let f1 = mthTable(ftoi(self.attackTime * ss * pi))
  f3 = mthTable(ftoi((1.0'f32 - f3 * f3) * pi * ss))
  self.rightArm.rot.z = 0.0'f32
  self.leftArm.rot.z = 0.0'f32
  let f2 = 0.6'f32 * f1
  let f4 = 0.1'f32 - f2
  self.rightArm.rot.y = f2 - 0.1'f32
  self.leftArm.rot.y = f4
  let f1b = f3 * -0.4'f32 + f1 * 1.2'f32
  self.rightArm.rot.x = self.rightArm.rot.x - f1b
  self.leftArm.rot.x = self.leftArm.rot.x - f1b

proc prepareMobModel(self: SkeletonModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "skeletonmodel_prepareMobModel".} =
  self.bowAndArrow = mob.entityData.getInt64(6) != 0
  HumanoidModel_prepareMobModel(self, mob, time, r, a)
