import api
import gfxmodelstypes

proc construct(self: SignModel) {.impl: "signmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "sign")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 15, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  self.unk3c.addBox(Vec3(x: -12.0'f32, y: -14.0'f32, z: -1.0'f32), Vec3(x: 24.0'f32, y: 12.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk118.addBox(Vec3(x: -1.0'f32, y: -2.0'f32, z: -1.0'f32), Vec3(x: 2.0'f32, y: 13.0'f32, z: 2.0'f32), 0.0'f32)
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)

proc destruct(self: SignModel) {.impl: "signmodel_destruct".} =
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)

proc render(self: SignModel) {.impl: "signmodel_render".} =
  self.unk3c.render(self, 0.060606062'f32, false)
  self.unk118.render(self, 0.0625'f32, false)
