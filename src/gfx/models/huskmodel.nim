import api
import gfxmodelstypes

proc construct(self: HuskModel, geometry: GeometryPtr) {.impl: "huskmodel_construct".} =
  construct(ZombieModel(self), geometry)
  self.huskMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "husk")
  self.huskClothesMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "husk_clothes")
  construct(self.hat10f8, 0, 0, 64, 32)
  construct(self.leftSleeve, 0, 0, 64, 32)
  construct(self.rightSleeve, 0, 0, 64, 32)
  self.activeMaterial = addr self.huskMaterial
  discard self.hat10f8.load(geometry, "hat", nil)
  discard self.leftSleeve.load(geometry, "leftSleeve", nil)
  discard self.rightSleeve.load(geometry, "rightSleeve", nil)
  self.hat10f8.material = addr self.huskClothesMaterial
  self.leftSleeve.material = addr self.huskClothesMaterial
  self.rightSleeve.material = addr self.huskClothesMaterial

proc destruct(self: HuskModel) {.impl: "huskmodel_destruct".} =
  destruct(self.rightSleeve)
  destruct(self.leftSleeve)
  destruct(self.hat10f8)
  destruct(self.huskClothesMaterial)
  destruct(self.huskMaterial)
  ZombieModel_destruct(self)

proc render(self: HuskModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "huskmodel_render".} =
  HumanoidModel_render(self, entity, time, r, bob, yRot, xRot, scale)
  Model.copyModelPart(self.head, self.hat10f8)
  Model.copyModelPart(self.leftArm, self.leftSleeve)
  Model.copyModelPart(self.rightArm, self.rightSleeve)
  if not self.young:
    self.hat10f8.render(self, scale, false)
  else:
    var mref = MatrixStack.World.push()
    matScale(mref.deref()[], 0.046875'f32 / scale)
    self.hat10f8.render(self, scale, false)
    destruct(mref)
  self.leftSleeve.render(self, scale, false)
  self.rightSleeve.render(self, scale, false)
