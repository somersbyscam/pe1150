import api
import gfxmodelstypes

proc construct(self: EvocationIllagerModel, geometry: GeometryPtr) {.impl: "evocationillagermodel_construct".} =
  construct(IllagerModel(self), geometry)
  self.evokerMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "evoker")
  self.activeMaterial = addr self.evokerMaterial

proc render(self: EvocationIllagerModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "evocationillagermodel_render".} =
  IllagerModel_render(self, entity, time, r, bob, yRot, xRot, scale)
  if not entity.getStatusFlag(EntityFlags(0x28)):
    self.arms.render(self, scale, false)
  else:
    self.rightarm.render(self, scale, false)
    self.leftarm.render(self, scale, false)

proc setupAnim(self: EvocationIllagerModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "evocationillagermodel_setupAnim".} =
  VillagerModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  self.rightarm.pos.z = 0.0'f32
  self.rightarm.pos.x = -5.0'f32
  self.leftarm.pos.z = 0.0'f32
  self.leftarm.pos.x = 5.0'f32
  let s = mthTable(ftoi(bob * 0.6662'f32 * Math.mSinScale + 16384.0'f32))
  self.rightarm.rot.x = s * 0.25'f32
  self.leftarm.rot.x = 0.25'f32 * s
  let pi = Math.PI
  self.rightarm.rot.z = 0.75'f32 * pi
  self.leftarm.rot.z = pi * -0.75'f32
  self.rightarm.rot.y = 0.0'f32
  self.leftarm.rot.y = 0.0'f32

proc destruct(self: EvocationIllagerModel) {.impl: "evocationillagermodel_destruct".} =
  destruct(self.evokerMaterial)
  IllagerModel_destruct(self)
