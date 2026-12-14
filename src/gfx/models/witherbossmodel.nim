import api
import gfxmodelstypes

proc construct(self: WitherBossModel, geometry: GeometryPtr, a1: bool) {.impl: "witherbossmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, if a1: "wither_boss_armor" else: "wither_boss")
  construct(self.upperBodyPart1, 0, 0, 64, 32)
  construct(self.upperBodyPart2, 0, 0, 64, 32)
  construct(self.upperBodyPart3, 0, 0, 64, 32)
  construct(self.head1, 0, 0, 64, 32)
  construct(self.head2, 0, 0, 64, 32)
  construct(self.head3, 0, 0, 64, 32)
  self.registerParts(self.upperBodyPart1)
  self.registerParts(self.upperBodyPart2)
  self.registerParts(self.upperBodyPart3)
  self.registerParts(self.head1)
  self.registerParts(self.head2)
  self.registerParts(self.head3)
  self.activeMaterial = addr self.defaultMaterial
  discard self.upperBodyPart1.load(geometry, "upperBodyPart1", nil)
  discard self.upperBodyPart2.load(geometry, "upperBodyPart2", nil)
  discard self.upperBodyPart3.load(geometry, "upperBodyPart3", nil)
  discard self.head1.load(geometry, "head1", nil)
  discard self.head2.load(geometry, "head2", nil)
  discard self.head3.load(geometry, "head3", nil)

proc render(self: WitherBossModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "witherbossmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.head1.render(self, scale, false)
  self.head2.render(self, scale, false)
  self.head3.render(self, scale, false)
  self.upperBodyPart1.render(self, scale, false)
  self.upperBodyPart2.render(self, scale, false)
  self.upperBodyPart3.render(self, scale, false)

proc setupAnim(self: WitherBossModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "witherbossmodel_setupAnim".} =
  let ss = Math.mSinScale
  let f2 = mthTable(ftoi(bob * 0.1'f32 * ss + 16384.0'f32))
  let pi = Math.PI
  let degrad = Math.DEGRAD
  let f9 = xRot * degrad
  var f8 = (0.05'f32 * f2 + 0.065'f32) * pi + f9
  self.upperBodyPart2.rot.x = f8
  f8 = f8 * ss
  let y = mthTable(ftoi(16384.0'f32 + f8)) * 10.0'f32 + 6.9'f32
  let z = 10.0'f32 * mthTable(ftoi(f8)) + -0.5'f32
  self.upperBodyPart3.setPos(Vec3(x: -2.0'f32, y: y, z: z))
  self.upperBodyPart3.rot.x = (f2 * 0.1'f32 + 0.265'f32) * pi
  self.head1.rot.y = degrad * yRot
  self.head1.rot.x = f9

proc prepareMobModel(self: WitherBossModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "witherbossmodel_prepareMobModel".} =
  let degrad = Math.DEGRAD
  var headRot = WitherBoss(mob).getHeadRot(0)
  self.head2.rot.y = (headRot.y - mob.yBodyRot) * degrad
  self.head2.rot.x = headRot.x * degrad
  headRot = WitherBoss(mob).getHeadRot(1)
  self.head3.rot.y = (headRot.y - mob.yBodyRot) * degrad
  self.head3.rot.x = degrad * headRot.x

proc destruct(self: WitherBossModel) {.impl: "witherbossmodel_destruct".} =
  destruct(self.head3)
  destruct(self.head2)
  destruct(self.head1)
  destruct(self.upperBodyPart3)
  destruct(self.upperBodyPart2)
  destruct(self.upperBodyPart1)
  destruct(self.defaultMaterial)
  Model_destruct(self)
