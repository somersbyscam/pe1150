import api
import gfxmodelstypes
import gamemath

proc construct(self: IronGolemModel, geometry: GeometryPtr) {.impl: "irongolemmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "iron_golem")
  construct(self.head, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.arm0, 0, 0, 64, 32)
  construct(self.arm1, 0, 0, 64, 32)
  construct(self.leg0, 0, 0, 64, 32)
  construct(self.leg1, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.body)
  self.registerParts(self.arm0)
  self.registerParts(self.arm1)
  self.registerParts(self.leg0)
  self.registerParts(self.leg1)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.arm0.load(geometry, "arm0", nil)
  discard self.arm1.load(geometry, "arm1", nil)
  discard self.leg0.load(geometry, "leg0", nil)
  discard self.leg1.load(geometry, "leg1", nil)
  self.leashOffset = Vec3(x: 0.0'f32, y: 0.6'f32, z: 0.4'f32)

proc render(self: IronGolemModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "irongolemmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.head.render(self, scale, false)
  self.body.render(self, scale, false)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)
  self.arm0.render(self, scale, false)
  self.arm1.render(self, scale, false)

proc setupAnim(self: IronGolemModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "irongolemmodel_setupAnim".} =
  let c = 0.0055555557'f32
  let pi = Math.PI
  self.head.rot.y = yRot * c * pi
  self.head.rot.x = c * xRot * pi
  let q = trunc(time * 0.07692308'f32)
  let w = float32(float64(q) * -13.0 + float64(time))
  let tri = abs(w + -6.5'f32) + -3.25'f32
  self.leg0.rot.x = -0.4615385'f32 * r * tri
  self.leg1.rot.x = r * 0.4615385'f32 * tri
  self.leg0.rot.y = 0.0'f32
  self.leg1.rot.y = 0.0'f32

proc triangleWave(self: IronGolemModel, t: float32, period: float32): float32 {.impl: "irongolemmodel_triangleWave".} =
  let q = trunc(t / period)
  let tail = float32(float64(t) - float64(period) * float64(q))
  (abs(-0.5'f32 * period + tail) - period * 0.25'f32) / (period * 0.25'f32)

proc prepareMobModel(self: IronGolemModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "irongolemmodel_prepareMobModel".} =
  var tick = IronGolem(mob).getAttackAnimationTick()
  if tick < 1:
    tick = IronGolem(mob).getOfferFlowerTick()
    if tick < 1:
      let q = trunc(time * 0.07692308'f32)
      let w = float32(float64(q) * -13.0 + float64(time))
      let f3 = (abs(w + -6.5'f32) + -3.25'f32) * 0.4615385'f32
      self.arm0.rot.x = (f3 + -0.2'f32) * r
      self.arm1.rot.x = (-0.2'f32 - f3) * r
    else:
      let q = trunc(float32(tick) * 0.014285714'f32)
      let w = float32(float64(q) * -70.0 + float64(tick))
      self.arm0.rot.x = (abs(w + -35.0'f32) + -17.5'f32) * 0.0014285714'f32 + -0.8'f32
      self.arm1.rot.x = 0.0'f32
  else:
    let t = float32(tick) - a
    let q = trunc(t * 0.1'f32)
    let w = float32(float64(q) * -10.0 + float64(t))
    let f2 = (abs(w + -5.0'f32) + -2.5'f32) * 0.6'f32 + -2.0'f32
    self.arm0.rot.x = f2
    self.arm1.rot.x = f2

proc destruct(self: IronGolemModel) {.impl: "irongolemmodel_destruct".} =
  destruct(self.leg1)
  destruct(self.leg0)
  destruct(self.arm1)
  destruct(self.arm0)
  destruct(self.body)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
