import api
import gfxmodelstypes

proc construct(self: StrayModel, geometry: GeometryPtr, a1: bool, a2: bool) {.impl: "straymodel_construct".} =
  construct(SkeletonModel(self), geometry, a1)
  let name = if a1: "armor" elif a2: "stray_clothes" else: "stray"
  self.material10ec = newMceMaterialPtr(MceRenderMaterialGroup.switchable, name)
  self.activeMaterial = addr self.material10ec

proc destruct(self: StrayModel) {.impl: "straymodel_destruct".} =
  destruct(self.material10ec)
  SkeletonModel_destruct(self)

proc render(self: StrayModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "straymodel_render".} =
  HumanoidModel_render(self, entity, time, r, bob, yRot, xRot, scale)
