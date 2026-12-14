import api
import gfxmodelstypes

proc construct(self: ShulkerBulletModel) {.impl: "shulkerbulletmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "shulker_bullet")
  construct(self.unk3c, 0, 0, 64, 32)
  self.registerParts(self.unk3c)
  self.activeMaterial = addr self.defaultMaterial
  self.unk3c.texOffs(0, 0)
  self.unk3c.addBox(Vec3(x: -4.0'f32, y: -4.0'f32, z: -1.0'f32), Vec3(x: 8.0'f32, y: 8.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk3c.texOffs(0, 10)
  self.unk3c.addBox(Vec3(x: -1.0'f32, y: -4.0'f32, z: -4.0'f32), Vec3(x: 2.0'f32, y: 8.0'f32, z: 8.0'f32), 0.0'f32)
  self.unk3c.texOffs(20, 0)
  self.unk3c.addBox(Vec3(x: -4.0'f32, y: -1.0'f32, z: -4.0'f32), Vec3(x: 8.0'f32, y: 2.0'f32, z: 8.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3.ZERO)

proc render(self: ShulkerBulletModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "shulkerbulletmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  let degrad = Math.DEGRAD
  self.unk3c.rot.y = yRot * degrad
  self.unk3c.rot.x = degrad * xRot
  self.unk3c.render(self, scale, false)

proc destruct(self: ShulkerBulletModel) {.impl: "shulkerbulletmodel_destruct".} =
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
