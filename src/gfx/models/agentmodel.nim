import api
import gfxmodelstypes
import gamemath

proc construct(self: AgentModel, geometry: GeometryPtr) {.impl: "agentmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "agent")
  construct(self.head, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.leftArm, 0, 0, 64, 32)
  construct(self.rightArm, 0, 0, 64, 32)
  construct(self.leftLeg, 0, 0, 64, 32)
  construct(self.rightLeg, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.body)
  self.registerParts(self.leftArm)
  self.registerParts(self.rightArm)
  self.registerParts(self.leftLeg)
  self.registerParts(self.rightLeg)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.leftArm.load(geometry, "leftArm", nil)
  discard self.rightArm.load(geometry, "rightArm", nil)
  discard self.leftLeg.load(geometry, "leftLeg", nil)
  discard self.rightLeg.load(geometry, "rightLeg", nil)

proc render(self: AgentModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "agentmodel_render".} =
  self.hovering = Agent(entity).isHovering()
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.head.render(self, scale, false)
  self.body.render(self, scale, false)
  self.leftLeg.render(self, scale, false)
  self.rightLeg.render(self, scale, false)
  self.leftArm.render(self, scale, false)
  self.rightArm.render(self, scale, false)

proc setupAnim(self: AgentModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "agentmodel_setupAnim".} =
  let c = 0.0055555557'f32
  let pi = Math.PI
  self.head.rot.y = yRot * c * pi
  self.head.rot.x = c * xRot * pi
  let q = trunc(time * 0.07692308'f32)
  let w = float32(float64(q) * -13.0 + float64(time))
  let tri = abs(w + -6.5'f32) + -3.25'f32
  let f2 = -0.4615385'f32 * r * tri
  self.leftLeg.rot.x = f2
  let f3 = r * 0.4615385'f32 * tri
  self.rightLeg.rot.x = f3
  self.leftLeg.rot.y = 0.0'f32
  self.rightLeg.rot.y = 0.0'f32
  let ss = Math.mSinScale
  let f4 = (mthTable(ftoi(0.1'f32 * bob * ss + 16384.0'f32)) + 1.0'f32) * 0.02'f32
  let f5 = mthTable(ftoi(float32(float64(bob) * 0.07) * ss)) * 0.08'f32
  self.rightArm.rot.z = f4
  self.leftArm.rot.z = -f4
  self.rightArm.rot.x = self.rightArm.rot.x + f5
  self.leftArm.rot.x = self.leftArm.rot.x - f5
  if self.hovering:
    let f6 = mthTable(ftoi(bob * 0.04'f32 * ss)) * 0.02'f32
    self.rightLeg.rot.x = f3 - f6
    self.leftLeg.rot.x = f2 + f6

proc triangleWave(self: AgentModel, t: float32, period: float32): float32 {.impl: "agentmodel_triangleWave".} =
  let q = trunc(t / period)
  let m = float32(float64(t) - float64(period) * float64(q))
  (abs(-0.5'f32 * period + m) - period * 0.25'f32) / (period * 0.25'f32)

proc prepareMobModel(self: AgentModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "agentmodel_prepareMobModel".} =
  let tick = Agent(mob).getSwingAnimationTick()
  let duration = Agent(mob).getSwingAnimationDuration()
  var res: float32
  if tick < 1:
    let q = trunc(time * 0.07692308'f32)
    let w = float32(float64(q) * -13.0 + float64(time))
    let f4 = (abs(w + -6.5'f32) + -3.25'f32) * 0.4615385'f32
    self.leftArm.rot.x = (f4 + -0.2'f32) * r
    res = (-0.2'f32 - f4) * r
  else:
    let d = float32(duration)
    let t = float32(tick) - a
    let q = trunc(t / d)
    let m = float32(float64(t) - float64(d) * float64(q))
    res = ((abs(-0.5'f32 * d + m) - d * 0.25'f32) / (d * 0.25'f32)) * 1.5'f32 + -2.0'f32
  self.rightArm.rot.x = res

proc destruct(self: AgentModel) {.impl: "agentmodel_destruct".} =
  destruct(self.rightLeg)
  destruct(self.leftLeg)
  destruct(self.rightArm)
  destruct(self.leftArm)
  destruct(self.body)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
