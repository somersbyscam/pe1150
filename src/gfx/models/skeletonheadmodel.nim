import api
import gfxmodelstypes

proc construct(self: SkeletonHeadModel, a0: int32, a1: int32, a2: int32, a3: int32) {.impl: "skeletonheadmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "mob_head")
  construct(self.unk3c, a0, a1, a2, a3)
  self.activeMaterial = addr self.defaultMaterial
  self.unk3c.addBox(Vec3(x: -4.0'f32, y: -7.9'f32, z: -4.0'f32), Vec3(x: 8.0'f32, y: 8.0'f32, z: 8.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32))
  self.registerParts(self.unk3c)

proc destruct(self: SkeletonHeadModel) {.impl: "skeletonheadmodel_destruct".} =
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)

proc render(self: SkeletonHeadModel) {.impl: "skeletonheadmodel_render".} =
  self.unk3c.render(self, 0.0625'f32, false)

proc render(self: SkeletonHeadModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "skeletonheadmodel_renderV2".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.unk3c.render(self, scale, false)

proc setupAnim(self: SkeletonHeadModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "skeletonheadmodel_setupAnim".} =
  let c = 0.0055555557'f32
  let pi = Math.PI
  self.unk3c.rot.y = yRot * c * pi
  self.unk3c.rot.x = c * xRot * pi
