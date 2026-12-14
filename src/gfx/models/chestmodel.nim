import api
import gfxmodelstypes

proc construct(self: ChestModel, a0: bool) {.impl: "chestmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "chest")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  self.unk2d0 = a0
  self.registerParts(self.unk3c)
  self.registerParts(self.unk1f4)
  self.registerParts(self.unk118)
  self.activeMaterial = addr self.defaultMaterial
  let width = if a0: 30.0'f32 else: 14.0'f32
  let texWidth = if a0: 128'i32 else: 64'i32
  assignTexPart(self.unk3c, 0, 0, texWidth, 64)
  self.unk3c.addBox(Vec3(x: 0.0'f32, y: -5.0'f32, z: -14.0'f32), Vec3(x: width, y: 5.0'f32, z: 14.0'f32), 0.01'f32)
  let px = if a0: -7.0'f32 else: 1.0'f32
  self.unk3c.pos = Vec3(x: px, y: 7.0'f32, z: 15.0'f32)
  assignTexPart(self.unk1f4, 0, 0, texWidth, 64)
  self.unk1f4.addBox(Vec3(x: -1.0'f32, y: -2.0'f32, z: -15.0'f32), Vec3(x: 2.0'f32, y: 4.0'f32, z: 1.0'f32), 0.0'f32)
  self.unk1f4.pos = Vec3(x: 8.0'f32, y: 7.0'f32, z: 15.0'f32)
  assignTexPart(self.unk118, 0, 19, texWidth, 64)
  self.unk118.addBox(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: width, y: 10.0'f32, z: 14.0'f32), 0.0'f32)
  self.unk118.pos = Vec3(x: px, y: 6.0'f32, z: 1.0'f32)

proc destruct(self: ChestModel) {.impl: "chestmodel_destruct".} =
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)

proc render(self: ChestModel) {.impl: "chestmodel_render".} =
  self.unk1f4.rot.x = self.unk3c.rot.x
  self.unk3c.render(self, 0.0625'f32, false)
  self.unk1f4.render(self, 0.0625'f32, false)
  self.unk118.render(self, 0.0625'f32, false)
