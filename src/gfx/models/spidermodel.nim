import api
import gfxmodelstypes

proc construct(self: SpiderModel, geometry: GeometryPtr) {.impl: "spidermodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "spider")
  construct(self.head, 0, 0, 64, 32)
  construct(self.body0, 0, 0, 64, 32)
  construct(self.body1, 0, 0, 64, 32)
  construct(self.leg0, 0, 0, 64, 32)
  construct(self.leg1, 0, 0, 64, 32)
  construct(self.leg2, 0, 0, 64, 32)
  construct(self.leg3, 0, 0, 64, 32)
  construct(self.leg4, 0, 0, 64, 32)
  construct(self.leg5, 0, 0, 64, 32)
  construct(self.leg6, 0, 0, 64, 32)
  construct(self.leg7, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.body0)
  self.registerParts(self.body1)
  self.registerParts(self.leg0)
  self.registerParts(self.leg1)
  self.registerParts(self.leg2)
  self.registerParts(self.leg3)
  self.registerParts(self.leg4)
  self.registerParts(self.leg5)
  self.registerParts(self.leg6)
  self.registerParts(self.leg7)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.body0.load(geometry, "body0", nil)
  discard self.body1.load(geometry, "body1", nil)
  discard self.leg0.load(geometry, "leg0", nil)
  discard self.leg1.load(geometry, "leg1", nil)
  discard self.leg2.load(geometry, "leg2", nil)
  discard self.leg3.load(geometry, "leg3", nil)
  discard self.leg4.load(geometry, "leg4", nil)
  discard self.leg5.load(geometry, "leg5", nil)
  discard self.leg6.load(geometry, "leg6", nil)
  discard self.leg7.load(geometry, "leg7", nil)

proc destruct(self: SpiderModel) {.impl: "spidermodel_destruct".} =
  destruct(self.leg7)
  destruct(self.leg6)
  destruct(self.leg5)
  destruct(self.leg4)
  destruct(self.leg3)
  destruct(self.leg2)
  destruct(self.leg1)
  destruct(self.leg0)
  destruct(self.body1)
  destruct(self.body0)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)

proc render(self: SpiderModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "spidermodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  var mref = MatrixStack.World.push()
  self.head.render(self, scale, false)
  self.body0.render(self, scale, false)
  self.body1.render(self, scale, false)
  self.leg0.render(self, scale, false)
  self.leg1.render(self, scale, false)
  self.leg2.render(self, scale, false)
  self.leg3.render(self, scale, false)
  self.leg4.render(self, scale, false)
  self.leg5.render(self, scale, false)
  self.leg6.render(self, scale, false)
  self.leg7.render(self, scale, false)
  destruct(mref)

proc setupAnim(self: SpiderModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "spidermodel_setupAnim".} =
  let c = 0.0055555557'f32
  let pi = Math.PI
  self.head.rot.y = yRot * c * pi
  self.head.rot.x = c * xRot * pi
  let f10 = 0.25'f32 * pi
  let f7 = -f10
  self.leg0.rot.z = f7
  self.leg1.rot.z = f10
  let f3a = -0.185'f32 * pi
  self.leg2.rot.z = f3a
  let f8a = 0.185'f32 * pi
  self.leg3.rot.z = f8a
  self.leg4.rot.z = f3a
  self.leg5.rot.z = f8a
  let f14 = 1.3324'f32 * time
  var f11 = time * 2.6648'f32
  let ss = Math.mSinScale
  let f8 = ss * f11 + 16384.0'f32
  let f4 = (pi + f11) * ss + 16384.0'f32
  var f9 = 0.5'f32 * pi
  let f5 = (f9 + f11) * ss + 16384.0'f32
  var f6 = 1.5'f32 * pi
  f11 = (f11 + f6) * ss + 16384.0'f32
  let f17 = 0.125'f32 * pi
  self.leg6.rot.z = f7
  self.leg7.rot.z = f10
  self.leg0.rot.y = f10
  self.leg1.rot.y = f7
  self.leg2.rot.y = f17
  let f15 = -f17
  self.leg3.rot.y = f15
  self.leg4.rot.y = f15
  self.leg5.rot.y = f17
  self.leg6.rot.y = f7
  self.leg7.rot.y = f10
  let f16 = r * 0.4'f32
  let f12 = abs(mthTable(ftoi(ss * f14)) * 0.4'f32) * r
  let f13 = abs(mthTable(ftoi((pi + f14) * ss)) * 0.4'f32) * r
  f9 = abs(mthTable(ftoi((f9 + f14) * ss)) * 0.4'f32) * r
  f6 = abs(0.4'f32 * mthTable(ftoi((f6 + f14) * ss))) * r
  let s1 = mthTable(ftoi(f8))
  let s2 = mthTable(ftoi(f4))
  let s3 = mthTable(ftoi(f5))
  let s4 = mthTable(ftoi(f11))
  self.leg0.rot.y = f10 - s1 * f16
  self.leg1.rot.y = s1 * f16 - f10
  self.leg2.rot.y = f17 - s2 * f16
  self.leg3.rot.y = s2 * f16 - f17
  self.leg4.rot.y = f15 - s3 * f16
  self.leg5.rot.y = s3 * f16 + f17
  self.leg6.rot.y = f7 - f16 * s4
  self.leg7.rot.y = f16 * s4 + f10
  self.leg0.rot.z = self.leg0.rot.z + f12
  self.leg1.rot.z = self.leg1.rot.z - f12
  self.leg2.rot.z = self.leg2.rot.z + f13
  self.leg3.rot.z = self.leg3.rot.z - f13
  self.leg4.rot.z = self.leg4.rot.z + f9
  self.leg5.rot.z = self.leg5.rot.z - f9
  self.leg6.rot.z = self.leg6.rot.z + f6
  self.leg7.rot.z = self.leg7.rot.z - f6
