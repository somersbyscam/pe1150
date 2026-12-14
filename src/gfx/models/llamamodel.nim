import api
import gfxmodelstypes

proc construct(self: LlamaModel, geometry: GeometryPtr) {.impl: "llamamodel_construct".} =
  construct(QuadrupedModel(self), geometry)
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "llama")
  construct(self.chest1, 0, 0, 64, 32)
  construct(self.chest2, 0, 0, 64, 32)
  self.registerParts(self.chest1)
  self.registerParts(self.chest2)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.chest1.load(geometry, "chest1", nil)
  discard self.chest2.load(geometry, "chest2", nil)
  discard self.leg0.load(geometry, "leg0", nil)
  discard self.leg1.load(geometry, "leg1", nil)
  discard self.leg2.load(geometry, "leg2", nil)
  discard self.leg3.load(geometry, "leg3", nil)
  self.leashOffset = Vec3(x: 0.0'f32, y: -0.7'f32, z: 0.5'f32)

proc render(self: LlamaModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "llamamodel_render".} =
  let chested = entity.isChested()
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  if not entity.isBaby():
    self.head.render(self, scale, false)
    self.body.render(self, scale, false)
    self.leg0.render(self, scale, false)
    self.leg1.render(self, scale, false)
    self.leg2.render(self, scale, false)
    self.leg3.render(self, scale, false)
  else:
    var mref = MatrixStack.World.push()
    matScale(mref.deref()[], 1.4285715'f32, 1.2987013'f32, 1.5873016'f32)
    var m = mref.deref()
    var f5 = -scale
    for i in 0 .. 3:
      m.m[12 + i] = f5 * m.m[4 + i] + m.m[12 + i] + scale * m.m[8 + i]
    self.head.render(self, scale, false)
    matScale(mref.deref()[], 0.90909088'f32, 0.8333333'f32, 0.625'f32)
    m = mref.deref()
    f5 = 4.0'f32 * scale
    let f6 = -5.0'f32 * scale
    for i in 0 .. 3:
      m.m[12 + i] = f5 * m.m[4 + i] + m.m[12 + i] + f6 * m.m[8 + i]
    self.body.render(self, scale, false)
    matScale(mref.deref()[], 0.90909088'f32, 0.45454544'f32, 0.90909088'f32)
    m = mref.deref()
    f5 = 14.0'f32 * scale
    for i in 0 .. 3:
      m.m[12 + i] = f5 * m.m[4 + i] + m.m[12 + i]
    self.leg0.render(self, scale, false)
    self.leg1.render(self, scale, false)
    self.leg2.render(self, scale, false)
    self.leg3.render(self, scale, false)
    destruct(mref)
  if chested:
    self.chest1.render(self, scale, false)
    self.chest2.render(self, scale, false)

proc destruct(self: LlamaModel) {.impl: "llamamodel_destruct".} =
  destruct(self.chest2)
  destruct(self.chest1)
  destruct(self.defaultMaterial)
  QuadrupedModel_destruct(self)
