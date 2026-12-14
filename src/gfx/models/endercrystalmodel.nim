import api
import gfxmodelstypes

proc construct(self: EnderCrystalModel) {.impl: "endercrystalmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "ender_crystal")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  self.registerParts(self.unk118)
  self.registerParts(self.unk3c)
  self.registerParts(self.unk1f4)
  self.activeMaterial = addr self.defaultMaterial
  assignTexPart(self.unk118, 0, 0, 64, 32)
  assignTexPart(self.unk3c, 32, 0, 64, 32)
  assignTexPart(self.unk1f4, 0, 16, 64, 32)
  self.unk118.addBox(Vec3(x: -4.0'f32, y: -4.0'f32, z: -4.0'f32), Vec3(x: 8.0'f32, y: 8.0'f32, z: 8.0'f32), 0.0'f32)
  self.unk3c.addBox(Vec3(x: -4.0'f32, y: -4.0'f32, z: -4.0'f32), Vec3(x: 8.0'f32, y: 8.0'f32, z: 8.0'f32), 0.0'f32)
  self.unk1f4.addBox(Vec3(x: -6.0'f32, y: 0.0'f32, z: -6.0'f32), Vec3(x: 12.0'f32, y: 4.0'f32, z: 12.0'f32), 0.0'f32)

proc render(self: EnderCrystalModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "endercrystalmodel_render".} =
  var mref = MatrixStack.World.push()
  matScale(mref.deref()[], 2.0'f32)
  var m = mref.deref()
  for i in 0 .. 3:
    m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * 0.25'f32
  if entity.getStatusFlag(EntityFlags(0x24)):
    self.unk1f4.render(self, scale, false)
  glmRotate(mref.deref()[], r, 0.0'f32, 1.0'f32, 0.0'f32)
  m = mref.deref()
  let ty = bob + 0.7'f32
  for i in 0 .. 3:
    m.m[12 + i] = ty * m.m[4 + i] + m.m[12 + i]
  glmRotate(mref.deref()[], 60.0'f32, 0.7071'f32, 0.0'f32, 0.7071'f32)
  self.unk118.render(self, scale, false)
  matScale(mref.deref()[], 0.875'f32)
  glmRotate(mref.deref()[], 60.0'f32, 0.7071'f32, 0.0'f32, 0.7071'f32)
  glmRotate(mref.deref()[], r, 0.0'f32, 1.0'f32, 0.0'f32)
  self.unk118.render(self, scale, false)
  matScale(mref.deref()[], 0.875'f32)
  glmRotate(mref.deref()[], 60.0'f32, 0.7071'f32, 0.0'f32, 0.7071'f32)
  glmRotate(mref.deref()[], r, 0.0'f32, 1.0'f32, 0.0'f32)
  self.unk3c.render(self, scale, false)
  destruct(mref)

proc destruct(self: EnderCrystalModel) {.impl: "endercrystalmodel_destruct".} =
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
