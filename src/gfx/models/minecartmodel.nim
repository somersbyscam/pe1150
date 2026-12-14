import api
import gfxmodelstypes

proc construct(self: MinecartModel) {.impl: "minecartmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "minecart")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  construct(self.unk2d0, 0, 0, 64, 32)
  construct(self.unk3ac, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  let pi = Math.PI
  let half = 0.5'f32 * pi
  assignTexPart(self.unk3c, 0, 10, 64, 32)
  self.unk3c.addBox(Vec3(x: -10.0'f32, y: -8.0'f32, z: -1.0'f32), Vec3(x: 20.0'f32, y: 16.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: 4.0'f32, z: 0.0'f32))
  self.unk3c.rot.x = half
  assignTexPart(self.unk118, 0, 0, 64, 32)
  self.unk118.addBox(Vec3(x: -8.0'f32, y: -9.0'f32, z: -1.0'f32), Vec3(x: 16.0'f32, y: 8.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk118.setPos(Vec3(x: -9.0'f32, y: 4.0'f32, z: 0.0'f32))
  self.unk118.rot.y = 1.5'f32 * pi
  assignTexPart(self.unk1f4, 0, 0, 64, 32)
  self.unk1f4.addBox(Vec3(x: -8.0'f32, y: -9.0'f32, z: -1.0'f32), Vec3(x: 16.0'f32, y: 8.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk1f4.setPos(Vec3(x: 9.0'f32, y: 4.0'f32, z: 0.0'f32))
  self.unk1f4.rot.y = half
  assignTexPart(self.unk2d0, 0, 0, 64, 32)
  self.unk2d0.addBox(Vec3(x: -8.0'f32, y: -9.0'f32, z: -1.0'f32), Vec3(x: 16.0'f32, y: 8.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk2d0.setPos(Vec3(x: 0.0'f32, y: 4.0'f32, z: -7.0'f32))
  self.unk2d0.rot.y = pi
  assignTexPart(self.unk3ac, 0, 0, 64, 32)
  self.unk3ac.addBox(Vec3(x: -8.0'f32, y: -9.0'f32, z: -1.0'f32), Vec3(x: 16.0'f32, y: 8.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk3ac.setPos(Vec3(x: 0.0'f32, y: 4.0'f32, z: 7.0'f32))
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.registerParts(self.unk1f4)
  self.registerParts(self.unk2d0)
  self.registerParts(self.unk3ac)

proc render(self: MinecartModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "minecartmodel_render".} =
  self.unk3c.render(self, scale, false)
  self.unk118.render(self, scale, false)
  self.unk1f4.render(self, scale, false)
  self.unk2d0.render(self, scale, false)
  self.unk3ac.render(self, scale, false)

proc destruct(self: MinecartModel) {.impl: "minecartmodel_destruct".} =
  destruct(self.unk3ac)
  destruct(self.unk2d0)
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
