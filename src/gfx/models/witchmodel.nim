import api
import gfxmodelstypes

proc construct(self: WitchModel, geometry: GeometryPtr) {.impl: "witchmodel_construct".} =
  construct(VillagerModel(self), geometry)
  self.witchMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "witch")
  construct(self.hat, 0, 0, 64, 32)
  construct(self.hat2, 0, 0, 64, 32)
  construct(self.hat3, 0, 0, 64, 32)
  construct(self.hat4, 0, 0, 64, 32)
  self.registerParts(self.hat)
  self.registerParts(self.hat2)
  self.registerParts(self.hat3)
  self.registerParts(self.hat4)
  self.activeMaterial = addr self.witchMaterial
  discard self.hat.load(geometry, "hat", nil)
  discard self.hat2.load(geometry, "hat2", nil)
  discard self.hat3.load(geometry, "hat3", nil)
  discard self.hat4.load(geometry, "hat4", nil)
  self.hat4.pos.x = self.hat4.pos.x - self.hat3.pos.x
  self.hat4.pos.y = self.hat4.pos.y - self.hat3.pos.y
  self.hat4.pos.z = self.hat4.pos.z - self.hat3.pos.z
  self.hat3.pos.x = self.hat3.pos.x - self.hat2.pos.x
  self.hat3.pos.y = self.hat3.pos.y - self.hat2.pos.y
  self.hat3.pos.z = self.hat3.pos.z - self.hat2.pos.z
  self.hat2.pos.x = self.hat2.pos.x - self.hat.pos.x
  self.hat2.pos.y = self.hat2.pos.y - self.hat.pos.y
  self.hat2.pos.z = self.hat2.pos.z - self.hat.pos.z
  self.hat.pos.x = self.hat.pos.x - self.head.pos.x
  self.hat.pos.y = self.hat.pos.y - self.head.pos.y
  self.hat.pos.z = self.hat.pos.z - self.head.pos.z
  self.head.addChild(addr self.hat)
  self.hat.addChild(addr self.hat2)
  self.hat2.addChild(addr self.hat3)
  self.hat3.addChild(addr self.hat4)

proc destruct(self: WitchModel) {.impl: "witchmodel_destruct".} =
  destruct(self.hat4)
  destruct(self.hat3)
  destruct(self.hat2)
  destruct(self.hat)
  destruct(self.witchMaterial)
  VillagerModel_destruct(self)

proc setupAnim(self: WitchModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "witchmodel_setupAnim".} =
  VillagerModel_setupAnim(self, time, r, bob, yRot, xRot, scale)
  let f3 = bob * 0.049999997'f32 * Math.mSinScale
  let pi = Math.PI
  self.nose.rot.x = mthTable(ftoi(f3)) * 0.025'f32 * pi
  self.nose.rot.y = 0.0'f32
  self.nose.rot.z = mthTable(ftoi(f3 + 16384.0'f32)) * 0.013888889'f32 * pi
  if self.unk564:
    self.nose.rot.x = -0.45'f32
