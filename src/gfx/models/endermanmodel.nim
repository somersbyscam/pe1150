import api
import gfxmodelstypes

proc construct(self: EnderManModel, geometry: GeometryPtr) {.impl: "endermanmodel_construct".} =
  construct(HumanoidModel(self), 0.0'f32, -14.0'f32, 64, 32)
  self.unk10d4 = false
  self.unk10d5 = false
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "enderman")
  self.endermanHeadMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "enderman_head")
  self.endermanScaryFaceMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "enderman_scary_face")
  construct(self.hat10fc, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  discard self.hat10fc.load(geometry, "hat", nil)
  self.hat10fc.material = addr self.endermanScaryFaceMaterial
  discard self.head.load(geometry, "head", nil)
  self.head.material = addr self.endermanHeadMaterial
  discard self.body.load(geometry, "body", nil)
  discard self.rightArm.load(geometry, "rightArm", nil)
  discard self.leftArm.load(geometry, "leftArm", nil)
  discard self.rightLeg.load(geometry, "rightLeg", nil)
  discard self.leftLeg.load(geometry, "leftLeg", nil)

proc destruct(self: EnderManModel) {.impl: "endermanmodel_destruct".} =
  destruct(self.hat10fc)
  destruct(self.endermanScaryFaceMaterial)
  destruct(self.endermanHeadMaterial)
  destruct(self.defaultMaterial)
  HumanoidModel_destruct(self)

proc render(self: EnderManModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "endermanmodel_render".} =
  HumanoidModel_render(self, entity, time, r, bob, yRot, xRot, scale)
  self.hat10fc.render(self, scale, false)

proc setupAnim(self: EnderManModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "endermanmodel_setupAnim".} =
  let negZero = cast[float32](0x80000000'u32)
  HumanoidModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  self.head.visible = true
  self.body.rot.x = 0.0'f32
  self.body.pos.y = -14.0'f32
  self.body.pos.z = negZero
  self.rightArm.rot.x = self.rightArm.rot.x * 0.5'f32
  self.leftArm.rot.x = self.leftArm.rot.x * 0.5'f32
  self.rightLeg.rot.x = self.rightLeg.rot.x * 0.5'f32
  self.leftLeg.rot.x = 0.5'f32 * self.leftLeg.rot.x
  for part in [addr self.rightArm, addr self.leftArm, addr self.rightLeg, addr self.leftLeg]:
    if 0.4'f32 < part.rot.x:
      part.rot.x = 0.4'f32
    if not (part.rot.x >= -0.4'f32):
      part.rot.x = -0.4'f32
  if self.unk10d4:
    self.rightArm.rot.x = -0.5'f32
    self.leftArm.rot.x = -0.5'f32
    self.rightArm.rot.z = 0.05'f32
    self.leftArm.rot.z = -0.05'f32
  self.rightArm.pos.z = 0.0'f32
  self.leftArm.pos.z = 0.0'f32
  self.rightLeg.pos.z = 0.0'f32
  self.leftLeg.pos.z = 0.0'f32
  self.rightLeg.pos.y = -5.0'f32
  self.leftLeg.pos.y = -5.0'f32
  self.head.pos.z = negZero
  self.head.pos.y = -13.0'f32
  self.hat10fc.pos.x = self.head.pos.x
  self.hat10fc.pos.y = -13.0'f32
  self.hat10fc.pos.z = negZero
  self.hat10fc.rot = self.head.rot
  if self.unk10d5:
    self.head.pos.y = -18.0'f32
