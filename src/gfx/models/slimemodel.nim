import api
import gfxmodelstypes

proc construct(self: SlimeModel, geometry: GeometryPtr) {.impl: "slimemodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "slime")
  construct(self.cube, 0, 0, 64, 32)
  construct(self.eye0, 0, 0, 64, 32)
  construct(self.eye1, 0, 0, 64, 32)
  construct(self.mouth, 0, 0, 64, 32)
  self.registerParts(self.cube)
  self.registerParts(self.eye0)
  self.registerParts(self.eye1)
  self.registerParts(self.mouth)
  self.activeMaterial = addr self.defaultMaterial
  discard self.cube.load(geometry, "cube", nil)
  discard self.eye0.load(geometry, "eye0", nil)
  discard self.eye1.load(geometry, "eye1", nil)
  discard self.mouth.load(geometry, "mouth", nil)

proc render(self: SlimeModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "slimemodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.cube.render(self, scale, false)
  self.eye0.render(self, scale, false)
  self.eye1.render(self, scale, false)
  self.mouth.render(self, scale, false)

proc destruct(self: SlimeModel) {.impl: "slimemodel_destruct".} =
  destruct(self.mouth)
  destruct(self.eye1)
  destruct(self.eye0)
  destruct(self.cube)
  destruct(self.defaultMaterial)
  Model_destruct(self)
