import api
import gfxmodelstypes

proc construct(self: LlamaSpitModel, geometry: GeometryPtr) {.impl: "llamaspitmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "llama_spit")
  construct(self.body, 0, 0, 64, 32)
  self.registerParts(self.body)
  self.activeMaterial = addr self.defaultMaterial
  discard self.body.load(geometry, "body", nil)

proc render(self: LlamaSpitModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "llamaspitmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.body.render(self, scale, false)

proc destruct(self: LlamaSpitModel) {.impl: "llamaspitmodel_destruct".} =
  destruct(self.body)
  destruct(self.defaultMaterial)
  Model_destruct(self)
