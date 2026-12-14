import api
import gfxmodelstypes

proc tentacles(self: SquidModel): array[8, ptr ModelPart] =
  [addr self.tentacle1, addr self.tentacle2, addr self.tentacle3, addr self.tentacle4,
   addr self.tentacle5, addr self.tentacle6, addr self.tentacle7, addr self.tentacle8]

proc construct(self: SquidModel, geometry: GeometryPtr) {.impl: "squidmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "squid")
  construct(self.body, 0, 0, 64, 32)
  construct(self.tentacle1, 0, 0, 64, 32)
  construct(self.tentacle2, 0, 0, 64, 32)
  construct(self.tentacle3, 0, 0, 64, 32)
  construct(self.tentacle4, 0, 0, 64, 32)
  construct(self.tentacle5, 0, 0, 64, 32)
  construct(self.tentacle6, 0, 0, 64, 32)
  construct(self.tentacle7, 0, 0, 64, 32)
  construct(self.tentacle8, 0, 0, 64, 32)
  self.registerParts(self.body)
  self.activeMaterial = addr self.defaultMaterial
  let tents = self.tentacles()
  for i in 0 ..< 8:
    self.registerParts(tents[i][])
  discard self.body.load(geometry, "body", nil)
  for i in 0 ..< 8:
    discard tents[i][].load(geometry, "tentacle" & $(i + 1), nil)
  self.leashOffset = Vec3(x: 0.0'f32, y: -1.5'f32, z: 0.0'f32)

proc render(self: SquidModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "squidmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  var mref = MatrixStack.World.push()
  if self.young:
    let m = mref.deref()
    let t4 = m.m[5] * 0.75'f32
    let t5 = m.m[6] * 0.75'f32
    let t6 = m.m[7] * 0.75'f32
    m.m[12] = m.m[4] * 0.75'f32 + m.m[12]
    m.m[13] = t4 + m.m[13]
    m.m[14] = t5 + m.m[14]
    m.m[15] = t6 + m.m[15]
  if not entity.isInWater():
    var t = Matrix()
    t.m[0] = 1.0'f32
    t.m[5] = 1.0'f32
    t.m[10] = 1.0'f32
    t.m[13] = if entity.isBaby(): 0.2'f32 else: 0.4'f32
    t.m[15] = 1.0'f32
    mref.assign(glmMul(t, mref.deref()[]))
  self.body.render(self, scale, false)
  let tents = self.tentacles()
  for i in 0 ..< 8:
    tents[i][].render(self, scale, false)
  destruct(mref)

proc setupAnim(self: SquidModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "squidmodel_setupAnim".} =
  for part in self.tentacles():
    part[].rot.x = bob

proc destruct(self: SquidModel) {.impl: "squidmodel_destruct".} =
  destruct(self.tentacle8)
  destruct(self.tentacle7)
  destruct(self.tentacle6)
  destruct(self.tentacle5)
  destruct(self.tentacle4)
  destruct(self.tentacle3)
  destruct(self.tentacle2)
  destruct(self.tentacle1)
  destruct(self.body)
  destruct(self.defaultMaterial)
  Model_destruct(self)
