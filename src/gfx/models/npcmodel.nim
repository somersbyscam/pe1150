import api
import gfxmodelstypes

proc construct(self: NPCModel, geometry: GeometryPtr) {.impl: "npcmodel_construct".} =
  construct(HumanoidModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "npc")
  construct(self.arms, 0, 0, 64, 32)
  construct(self.leg0, 0, 0, 64, 32)
  construct(self.leg1, 0, 0, 64, 32)
  construct(self.nose, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  discard self.nose.load(geometry, "nose", nil)
  discard self.arms.load(geometry, "arms", nil)
  discard self.leg0.load(geometry, "leg0", nil)
  discard self.leg1.load(geometry, "leg1", nil)
  self.head.addChild(addr self.nose)
  self.registerParts(self.arms)
  self.registerParts(self.leg0)
  self.registerParts(self.leg1)
  self.registerParts(self.nose)

proc render(self: NPCModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "npcmodel_render".} =
  HumanoidModel_render(self, entity, time, r, bob, yRot, xRot, scale)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)
  self.arms.render(self, scale, false)

proc setupAnim(self: NPCModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "npcmodel_setupAnim".} =
  HumanoidModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  self.arms.pos.y = 3.0'f32
  self.arms.pos.z = -1.0'f32
  self.arms.rot.x = -0.75'f32
  let ss = Math.mSinScale
  let f4 = time * 0.6662'f32
  let f5 = r * 0.7'f32
  self.leg0.rot.x = mthTable(ftoi(ss * f4 + 16384.0'f32)) * f5
  self.leg1.rot.x = f5 * mthTable(ftoi((f4 + Math.PI) * ss + 16384.0'f32))
  self.leg0.rot.y = 0.0'f32
  self.leg1.rot.y = 0.0'f32

proc renderGui(self: NPCModel, a0: float32, a1: bool) {.impl: "npcmodel_renderGui".} =
  self.setupAnim(a0, 0.01'f32, 0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32)
  setGuiShaderConstants()
  self.head.render(self, 1.0'f32, false)
  self.body.render(self, 1.0'f32, false)
  self.rightArm.render(self, 1.0'f32, false)
  self.leftArm.render(self, 1.0'f32, false)
  self.rightLeg.render(self, 1.0'f32, false)
  self.leftLeg.render(self, 1.0'f32, false)
  self.hat.render(self, 1.0'f32, false)
  self.leg0.render(self, 1.0'f32, false)
  self.leg1.render(self, 1.0'f32, false)
  self.nose.render(self, 1.0'f32, false)
  self.arms.render(self, 1.0'f32, false)

proc destruct(self: NPCModel) {.impl: "npcmodel_destruct".} =
  destruct(self.nose)
  destruct(self.leg1)
  destruct(self.leg0)
  destruct(self.arms)
  destruct(self.defaultMaterial)
  HumanoidModel_destruct(self)
