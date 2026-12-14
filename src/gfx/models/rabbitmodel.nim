import api
import gfxmodelstypes

proc construct(self: RabbitModel, geometry: GeometryPtr) {.impl: "rabbitmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "rabbit")
  construct(self.rearFootLeft, 0, 0, 64, 32)
  construct(self.rearFootRight, 0, 0, 64, 32)
  construct(self.haunchLeft, 0, 0, 64, 32)
  construct(self.haunchRight, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.frontLegLeft, 0, 0, 64, 32)
  construct(self.frontLegRight, 0, 0, 64, 32)
  construct(self.head, 0, 0, 64, 32)
  construct(self.earRight, 0, 0, 64, 32)
  construct(self.earLeft, 0, 0, 64, 32)
  construct(self.tail, 0, 0, 64, 32)
  construct(self.nose, 0, 0, 64, 32)
  self.jumpFactor = 0.0'f32
  self.registerParts(self.rearFootLeft)
  self.registerParts(self.rearFootRight)
  self.registerParts(self.haunchLeft)
  self.registerParts(self.haunchRight)
  self.registerParts(self.body)
  self.registerParts(self.frontLegLeft)
  self.registerParts(self.frontLegRight)
  self.registerParts(self.head)
  self.registerParts(self.earRight)
  self.registerParts(self.earLeft)
  self.registerParts(self.tail)
  self.registerParts(self.nose)
  self.activeMaterial = addr self.defaultMaterial
  discard self.rearFootLeft.load(geometry, "rearFootLeft", nil)
  discard self.rearFootRight.load(geometry, "rearFootRight", nil)
  discard self.haunchLeft.load(geometry, "haunchLeft", nil)
  discard self.haunchRight.load(geometry, "haunchRight", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.frontLegLeft.load(geometry, "frontLegLeft", nil)
  discard self.frontLegRight.load(geometry, "frontLegRight", nil)
  discard self.head.load(geometry, "head", nil)
  discard self.earRight.load(geometry, "earRight", nil)
  discard self.earLeft.load(geometry, "earLeft", nil)
  discard self.tail.load(geometry, "tail", nil)
  discard self.nose.load(geometry, "nose", nil)
  self.leashOffset = Vec3(x: 0.0'f32, y: -1.1'f32, z: 0.0'f32)

proc setRotation(self: RabbitModel, part: var ModelPart, x: float32, y: float32, z: float32) {.impl: "rabbitmodel_setRotation".} =
  part.rot.x = x
  part.rot.y = y
  part.rot.z = z

proc render(self: RabbitModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "rabbitmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  if not self.young:
    self.rearFootLeft.render(self, scale, false)
    self.rearFootRight.render(self, scale, false)
    self.haunchLeft.render(self, scale, false)
    self.haunchRight.render(self, scale, false)
    self.body.render(self, scale, false)
    self.frontLegLeft.render(self, scale, false)
    self.frontLegRight.render(self, scale, false)
    self.head.render(self, scale, false)
    self.earRight.render(self, scale, false)
    self.earLeft.render(self, scale, false)
    self.tail.render(self, scale, false)
    self.nose.render(self, scale, false)
  else:
    var mref = MatrixStack.World.push()
    matScale(mref.deref()[], 1.5'f32)
    let m = mref.deref()
    let ty = -4.0'f32 * scale
    for i in 0 .. 3:
      m.m[12 + i] = ty * m.m[4 + i] + m.m[12 + i] + scale * m.m[8 + i]
    self.head.render(self, scale, false)
    self.earLeft.render(self, scale, false)
    self.earRight.render(self, scale, false)
    self.nose.render(self, scale, false)
    destruct(mref)
    self.rearFootLeft.render(self, scale, false)
    self.rearFootRight.render(self, scale, false)
    self.haunchLeft.render(self, scale, false)
    self.haunchRight.render(self, scale, false)
    self.body.render(self, scale, false)
    self.frontLegLeft.render(self, scale, false)
    self.frontLegRight.render(self, scale, false)
    self.tail.render(self, scale, false)

proc setupAnim(self: RabbitModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "rabbitmodel_setupAnim".} =
  let degrad = Math.DEGRAD
  var f2 = xRot * degrad
  self.earLeft.rot.x = f2
  self.earRight.rot.x = f2
  self.head.rot.x = f2
  self.nose.rot.x = f2
  self.head.rot.y = degrad * yRot
  self.nose.rot.y = degrad * yRot
  self.earRight.rot.y = (-15.0'f32 + yRot) * degrad
  self.earLeft.rot.y = (yRot + 15.0'f32) * degrad
  f2 = 50.0'f32 * self.jumpFactor
  let f3 = (-21.0'f32 + f2) * degrad
  self.haunchRight.rot.x = f3
  self.haunchLeft.rot.x = f3
  f2 = f2 * degrad
  self.rearFootRight.rot.x = f2
  self.rearFootLeft.rot.x = f2
  let f1 = (self.jumpFactor * -40.0'f32 + -11.0'f32) * degrad
  self.frontLegRight.rot.x = f1
  self.frontLegLeft.rot.x = f1

proc prepareMobModel(self: RabbitModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "rabbitmodel_prepareMobModel".} =
  let jc = Rabbit(mob).getJumpCompletion(a)
  self.jumpFactor = mthTable(ftoi(Math.PI * jc * Math.mSinScale))

proc destruct(self: RabbitModel) {.impl: "rabbitmodel_destruct".} =
  destruct(self.nose)
  destruct(self.tail)
  destruct(self.earLeft)
  destruct(self.earRight)
  destruct(self.head)
  destruct(self.frontLegRight)
  destruct(self.frontLegLeft)
  destruct(self.body)
  destruct(self.haunchRight)
  destruct(self.haunchLeft)
  destruct(self.rearFootRight)
  destruct(self.rearFootLeft)
  destruct(self.defaultMaterial)
  Model_destruct(self)
