import api
import gfxmodelstypes

proc construct(self: SnowGolemModel, geometry: GeometryPtr) {.impl: "snowgolemmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "snow_golem")
  self.snowGolemPumpkinMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "snow_golem_pumpkin")
  construct(self.piece1, 0, 0, 64, 32)
  construct(self.piece2, 0, 0, 64, 32)
  construct(self.head, 0, 0, 64, 32)
  construct(self.arm1, 0, 0, 64, 32)
  construct(self.arm2, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.arm1)
  self.registerParts(self.arm2)
  self.registerParts(self.piece1)
  self.registerParts(self.piece2)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.arm1.load(geometry, "arm1", nil)
  discard self.arm2.load(geometry, "arm2", nil)
  discard self.piece1.load(geometry, "piece1", nil)
  discard self.piece2.load(geometry, "piece2", nil)
  self.leashOffset = Vec3(x: 0.0'f32, y: -0.16'f32, z: 0.2'f32)

proc render(self: SnowGolemModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "snowgolemmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.piece1.render(self, scale, false)
  self.piece2.render(self, scale, false)
  self.head.render(self, scale, false)
  self.arm1.render(self, scale, false)
  self.arm2.render(self, scale, false)

proc setupAnim(self: SnowGolemModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "snowgolemmodel_setupAnim".} =
  let c = 0.0055555557'f32
  let pi = Math.PI
  self.head.rot.y = c * pi * yRot
  self.head.rot.x = c * xRot * pi
  let f4 = yRot * 0.0013888889'f32 * pi
  self.piece1.rot.y = f4
  let ss = Math.mSinScale
  let f2 = mthTable(ftoi(ss * f4))
  let f3 = mthTable(ftoi(ss * f4 + 16384.0'f32))
  self.arm1.rot.z = 1.0'f32
  self.arm2.rot.z = -1.0'f32
  self.arm1.rot.y = f4
  self.arm2.rot.y = f4 + pi
  self.arm1.pos.x = f3 * 5.0'f32
  self.arm1.pos.z = f2 * -5.0'f32
  self.arm2.pos.x = f3 * -5.0'f32
  self.arm2.pos.z = f2 * 5.0'f32

proc destruct(self: SnowGolemModel) {.impl: "snowgolemmodel_destruct".} =
  destruct(self.arm2)
  destruct(self.arm1)
  destruct(self.head)
  destruct(self.piece2)
  destruct(self.piece1)
  destruct(self.snowGolemPumpkinMaterial)
  destruct(self.defaultMaterial)
  Model_destruct(self)
