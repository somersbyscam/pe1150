import api
import gfxmodelstypes

proc construct(self: PolarBearModel, geometry: GeometryPtr) {.impl: "polarbearmodel_construct".} =
  construct(QuadrupedModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "polar_bear")
  self.activeMaterial = addr self.defaultMaterial
  self.leashOffset = Vec3(x: 0.0'f32, y: -0.7'f32, z: 0.5'f32)

proc render(self: PolarBearModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "polarbearmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  if not entity.isBaby():
    self.head.render(self, scale, false)
  else:
    self.yHeadOffs = -1.0'f32
    self.zHeadOffs = 3.0'f32
    var mref = MatrixStack.World.push()
    matScale(mref.deref()[], 1.25'f32)
    let m = mref.deref()
    let ty = self.yHeadOffs * scale
    let tz = self.zHeadOffs * scale
    for i in 0 .. 3:
      m.m[12 + i] = ty * m.m[4 + i] + m.m[12 + i] + tz * m.m[8 + i]
    self.head.render(self, scale, false)
    destruct(mref)
  self.body.render(self, scale, false)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)
  self.leg2.render(self, scale, false)
  self.leg3.render(self, scale, false)

proc setupAnim(self: PolarBearModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "polarbearmodel_setupAnim".} =
  QuadrupedModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  let f1 = self.unk63c
  let f2 = self.unk640
  self.body.pos.y = 11.0'f32 * f2 + 9.0'f32 * f1
  let pi = Math.PI
  self.body.rot.x = -0.35'f32 * pi * f2 + 0.5'f32 * pi
  let f4 = -6.0'f32 * f2 + 14.0'f32 * f1
  self.leg2.pos.y = f4
  let f5 = -4.0'f32 * f2 + -8.0'f32 * f1
  self.leg2.pos.z = f5
  let f6 = 0.45'f32 * f2 * pi
  self.leg2.rot.x = self.leg2.rot.x - f6
  self.leg3.pos.y = f4
  self.leg3.pos.z = f5
  self.leg3.rot.x = self.leg3.rot.x - f6
  self.head.pos.y = -12.0'f32 * f2 + 10.0'f32 * f1
  self.head.pos.z = -3.0'f32 * f2 + f1 * -16.0'f32
  self.head.rot.x = f2 * 0.15'f32 * pi + self.head.rot.x

proc prepareMobModel(self: PolarBearModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "polarbearmodel_prepareMobModel".} =
  let s = PolarBear(mob).getStandingAnimationScale(a)
  let f2 = s * s
  self.unk640 = f2
  self.unk63c = 1.0'f32 - f2

proc destruct(self: PolarBearModel) {.impl: "polarbearmodel_destruct".} =
  destruct(self.defaultMaterial)
  QuadrupedModel_destruct(self)
