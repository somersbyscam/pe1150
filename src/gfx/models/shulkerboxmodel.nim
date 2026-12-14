import api
import gfxmodelstypes

proc construct(self: ShulkerBoxModel, geometry: GeometryPtr) {.impl: "shulkerboxmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "shulker_box")
  construct(self.unk3c, 0, 0, 64, 64)
  construct(self.unk118, 0, 28, 64, 64)
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.activeMaterial = addr self.defaultMaterial
  self.unk3c.addBox(Vec3(x: -8.0'f32, y: -16.0'f32, z: -8.0'f32), Vec3(x: 16.0'f32, y: 12.0'f32, z: 16.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: 24.0'f32, z: 0.0'f32))
  self.unk118.addBox(Vec3(x: -8.0'f32, y: -8.0'f32, z: -8.0'f32), Vec3(x: 16.0'f32, y: 8.0'f32, z: 16.0'f32), 0.0'f32)
  self.unk118.setPos(Vec3(x: 0.0'f32, y: 24.0'f32, z: 0.0'f32))

proc destruct(self: ShulkerBoxModel) {.impl: "shulkerboxmodel_destruct".} =
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)

proc render(self: ShulkerBoxModel) {.impl: "shulkerboxmodel_render".} =
  let y = self.unk1f4 * 8.0'f32 + 24.0'f32
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: y, z: 0.0'f32))
  self.unk3c.rot.y = (self.unk1f4 + self.unk1f4) * Math.PI
  var mref = MatrixStack.World.push()
  self.unk3c.render(self, 1.0'f32, false)
  self.unk118.render(self, 1.0'f32, false)
  destruct(mref)
