import api
import gfxmodelstypes

proc construct(self: LeashKnotModel) {.impl: "leashknotmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "leash_knot")
  construct(self.unk3c, 0, 0, 64, 32)
  self.registerParts(self.unk3c)
  self.activeMaterial = addr self.defaultMaterial
  self.unk3c.addBox(Vec3(x: -3.0'f32, y: -6.0'f32, z: -3.0'f32), Vec3(x: 6.0'f32, y: 8.0'f32, z: 6.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32))

proc render(self: LeashKnotModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "leashknotmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.unk3c.render(self, scale, false)

proc setupAnim(self: LeashKnotModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "leashknotmodel_setupAnim".} =
  let k = 1.0'f32 / Math.RADDEG
  self.unk3c.rot.x = xRot * k
  self.unk3c.rot.y = k * yRot

proc destruct(self: LeashKnotModel) {.impl: "leashknotmodel_destruct".} =
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
