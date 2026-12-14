import api
import gfxmodelstypes

proc construct(self: IllagerModel, geometry: GeometryPtr) {.impl: "illagermodel_construct".} =
  construct(VillagerModel(self), geometry)
  construct(self.leftarm, 0, 0, 64, 32)
  construct(self.rightarm, 0, 0, 64, 32)
  discard self.rightarm.load(geometry, "rightarm", nil)
  discard self.leftarm.load(geometry, "leftarm", nil)

proc render(self: IllagerModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "illagermodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.head.render(self, scale, false)
  self.body.render(self, scale, false)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)

proc destruct(self: IllagerModel) {.impl: "illagermodel_destruct".} =
  destruct(self.rightarm)
  destruct(self.leftarm)
  VillagerModel_destruct(self)
