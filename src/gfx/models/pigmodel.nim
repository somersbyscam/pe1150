import api
import gfxmodelstypes

proc construct(self: PigModel, geometry: GeometryPtr) {.impl: "pigmodel_construct".} =
  construct(QuadrupedModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "pig")
  self.activeMaterial = addr self.defaultMaterial
  self.yHeadOffs = -8.0'f32
  self.leashOffset = Vec3(x: 0.0'f32, y: -0.9'f32, z: 0.44'f32)

proc prepareMobModel(self: PigModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "pigmodel_prepareMobModel".} =
  if not mob.getBoostableComponent().isNil:
    let boost = mob.getBoostableComponent()
    if boost[].isBoosting():

      mob.rot.x = r * 5.0'f32 * mthTable(ftoi(time * 0.3'f32 * Math.mSinScale + 16384.0'f32)) + mob.rot.x

proc destruct(self: PigModel) {.impl: "pigmodel_destruct".} =
  destruct(self.defaultMaterial)
  QuadrupedModel_destruct(self)
