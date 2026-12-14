import api
import gfxmodelstypes

proc construct(self: CowModel, geometry: GeometryPtr, a1: bool) {.impl: "cowmodel_construct".} =
  construct(QuadrupedModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, if a1: "mooshroom" else: "cow")
  self.mooshroomMushroomsMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "mooshroom_mushrooms")
  self.activeMaterial = addr self.defaultMaterial
  self.zHeadOffs += 2.0'f32
  self.leashOffset = Vec3(x: 0.0'f32, y: -0.5'f32, z: 0.5'f32)

proc destruct(self: CowModel) {.impl: "cowmodel_destruct".} =
  destruct(self.mooshroomMushroomsMaterial)
  destruct(self.defaultMaterial)
  QuadrupedModel_destruct(self)
