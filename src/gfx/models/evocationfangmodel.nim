import api
import gfxmodelstypes

proc construct(self: EvocationFangModel) {.impl: "evocationfangmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "fang")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.registerParts(self.unk1f4)
  self.activeMaterial = addr self.defaultMaterial
  self.unk3c.addBox(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 10.0'f32, y: 12.0'f32, z: 10.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3(x: -5.0'f32, y: 22.0'f32, z: -5.0'f32))
  self.unk118.texOffs(40, 0)
  self.unk118.addBox(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 4.0'f32, y: 14.0'f32, z: 8.0'f32), 0.01'f32)
  self.unk118.setPos(Vec3(x: 1.5'f32, y: 22.0'f32, z: -4.0'f32))
  self.unk1f4.texOffs(40, 0)
  self.unk1f4.addBox(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 4.0'f32, y: 14.0'f32, z: 8.0'f32), 0.0'f32)
  self.unk1f4.setPos(Vec3(x: -1.5'f32, y: 22.0'f32, z: 4.0'f32))

proc render(self: EvocationFangModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "evocationfangmodel_render".} =
  var f2 = minss(time + time, 1.0'f32)
  let pi = Math.PI
  f2 = (1.0'f32 - f2 * f2 * f2) * 0.35'f32 * pi
  self.unk118.rot.z = pi - f2
  self.unk1f4.rot.z = f2 + pi
  self.unk1f4.rot.y = pi
  f2 = (time + mthTable(ftoi(2.7'f32 * time * Math.mSinScale))) * -7.2000003'f32 + 24.0'f32
  self.unk118.pos.y = f2
  self.unk1f4.pos.y = f2
  self.unk3c.pos.y = f2
  self.unk3c.render(self, scale, false)
  self.unk118.render(self, scale, false)
  self.unk1f4.render(self, scale, false)

proc destruct(self: EvocationFangModel) {.impl: "evocationfangmodel_destruct".} =
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
