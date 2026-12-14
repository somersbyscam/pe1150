import api
import gfxmodelstypes

proc destruct(self: PistonArmModel) {.impl: "pistonarmmodel_destruct".} =
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)

proc construct(self: PistonArmModel) {.impl: "pistonarmmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "piston_arm")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  assignTexPart(self.unk1f4, 0, 0, 128, 32)
  self.unk1f4.addBox(Vec3(x: -16.0'f32, y: -2.0'f32, z: -16.0'f32), Vec3(x: 16.0'f32, y: 4.0'f32, z: 16.0'f32), 0.0'f32)
  self.unk1f4.setPos(Vec3(x: 8.0'f32, y: 0.0'f32, z: 8.0'f32))
  assignTexPart(self.unk118, 64, 0, 128, 32)
  self.unk118.addBox(Vec3(x: -2.0'f32, y: 0.0'f32, z: -2.0'f32), Vec3(x: 4.0'f32, y: 8.0'f32, z: 4.0'f32), 0.0'f32)
  self.unk118.setPos(Vec3(x: 0.0'f32, y: 2.0'f32, z: 0.0'f32))
  assignTexPart(self.unk3c, 64, 18, 128, 32)
  self.unk3c.addBox(Vec3(x: -3.0'f32, y: 0.0'f32, z: -3.0'f32), Vec3(x: 6.0'f32, y: 8.0'f32, z: 6.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: 2.0'f32, z: 0.0'f32))
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.registerParts(self.unk1f4)

proc renderArm(self: PistonArmModel, progress: float32) {.impl: "pistonarmmodel_renderArm".} =
  let y = progress * 8.0'f32 + 2.0'f32
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: y, z: 0.0'f32))
  self.unk3c.render(self, 0.0625'f32, false)
  self.unk118.render(self, 0.0625'f32, false)
  self.unk1f4.render(self, 0.0625'f32, false)
