import api
import gfxmodelstypes

proc construct(self: VillagerModel, geometry: GeometryPtr) {.impl: "villagermodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "villager")
  construct(self.head, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.arms, 0, 0, 64, 32)
  construct(self.leg0, 0, 0, 64, 32)
  construct(self.leg1, 0, 0, 64, 32)
  construct(self.nose, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.nose.load(geometry, "nose", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.arms.load(geometry, "arms", nil)
  discard self.leg0.load(geometry, "leg0", nil)
  discard self.leg1.load(geometry, "leg1", nil)
  self.head.addChild(addr self.nose)
  self.registerParts(self.head)
  self.registerParts(self.nose)
  self.registerParts(self.body)
  self.registerParts(self.arms)
  self.registerParts(self.leg0)
  self.registerParts(self.leg1)

proc render(self: VillagerModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "villagermodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  if not self.young:
    self.head.render(self, scale, false)
  else:
    var mref = MatrixStack.World.push()
    matScale(mref.deref()[], 0.046875'f32 / scale)
    self.head.render(self, scale, false)
    destruct(mref)
  self.body.render(self, scale, false)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)
  self.arms.render(self, scale, false)

proc setupAnim(self: VillagerModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "villagermodel_setupAnim".} =
  let c = 0.0055555557'f32
  let pi = Math.PI
  self.head.rot.y = yRot * c * pi
  self.head.rot.x = c * xRot * pi
  self.arms.pos.y = 3.0'f32
  self.arms.pos.z = -1.0'f32
  self.arms.rot.x = -0.75'f32
  let ss = Math.mSinScale
  let f6 = time * 0.6662'f32
  let f5 = r * 0.7'f32
  self.leg0.rot.x = mthTable(ftoi(ss * f6 + 16384.0'f32)) * f5
  self.leg1.rot.x = f5 * mthTable(ftoi((f6 + pi) * ss + 16384.0'f32))
  self.leg0.rot.y = 0.0'f32
  self.leg1.rot.y = 0.0'f32

proc destruct(self: VillagerModel) {.impl: "villagermodel_destruct".} =
  destruct(self.nose)
  destruct(self.leg1)
  destruct(self.leg0)
  destruct(self.arms)
  destruct(self.body)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
