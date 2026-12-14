import api
import gfxmodelstypes

proc destruct(self: ZombieModel) {.impl: "zombiemodel_destruct".} =
  destruct(self.defaultMaterial)
  HumanoidModel_destruct(self)

proc setupAnim(self: ZombieModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "zombiemodel_setupAnim".} =
  HumanoidModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  if not (self.unk10cc < 3.4028235e38'f32) and not (self.unk10d0 < 3.4028235e38'f32):
    let pi = Math.PI
    let ss = Math.mSinScale
    let f5 = 1.0'f32 - self.attackTime
    let f4 = mthTable(ftoi(self.attackTime * ss * pi))
    let f5b = mthTable(ftoi((1.0'f32 - f5 * f5) * pi * ss))
    self.rightArm.rot.z = 0.0'f32
    self.leftArm.rot.z = 0.0'f32
    let f6 = 0.6'f32 * f4
    let f7 = 0.1'f32 - f6
    self.rightArm.rot.y = f6 - 0.1'f32
    self.leftArm.rot.y = f7
    let f2 = f4 * -1.2'f32 + pi * -0.5'f32 + f5b * 0.4'f32
    self.rightArm.rot.x = f2
    self.leftArm.rot.x = f2
    let f4b = mthTable(ftoi(0.09'f32 * bob * ss + 16384.0'f32)) * 0.05'f32 + 0.05'f32
    let f3 = 0.05'f32 * mthTable(ftoi(bob * 0.067'f32 * ss))
    self.rightArm.rot.z = f4b
    self.leftArm.rot.z = -f4b
    self.rightArm.rot.x = f2 + f3
    self.leftArm.rot.x = f2 - f3

proc construct(self: ZombieModel, geometry: GeometryPtr) {.impl: "zombiemodel_construct".} =
  construct(HumanoidModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "zombie")
  self.activeMaterial = addr self.defaultMaterial
