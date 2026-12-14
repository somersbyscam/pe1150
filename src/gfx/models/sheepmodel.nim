import api
import gfxmodelstypes

proc construct(self: SheepModel, geometry: GeometryPtr) {.impl: "sheepmodel_construct".} =
  construct(QuadrupedModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "sheep")
  self.activeMaterial = addr self.defaultMaterial
  self.leashOffset = Vec3(x: 0.0'f32, y: -0.44'f32, z: 0.6'f32)

proc setupAnim(self: SheepModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "sheepmodel_setupAnim".} =
  QuadrupedModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  self.head.rot.x = self.headXRot

proc prepareMobModel(self: SheepModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "sheepmodel_prepareMobModel".} =
  self.head.pos.y = Sheep(mob).getHeadEatPositionScale(a) * 9.0'f32 + 6.0'f32
  self.headXRot = Sheep(mob).getHeadEatAngleScale(a)

proc destruct(self: SheepModel) {.impl: "sheepmodel_destruct".} =
  destruct(self.defaultMaterial)
  QuadrupedModel_destruct(self)
