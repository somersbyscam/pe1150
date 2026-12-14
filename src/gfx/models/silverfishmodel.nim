import api
import gfxmodelstypes

proc construct(self: SilverfishModel, geometry: GeometryPtr) {.impl: "silverfishmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "silverfish")
  self.silverfishLayersMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "silverfish_layers")
  construct(self.unk70, 0, 0, 64, 32)
  construct(self.unk14c, 0, 0, 64, 32)
  construct(self.unk228, 0, 0, 64, 32)
  construct(self.unk304, 0, 0, 64, 32)
  construct(self.unk3e0, 0, 0, 64, 32)
  construct(self.unk4bc, 0, 0, 64, 32)
  construct(self.unk598, 0, 0, 64, 32)
  construct(self.unk674, 0, 0, 64, 32)
  construct(self.unk750, 0, 0, 64, 32)
  construct(self.unk82c, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  self.bodyParts[0] = addr self.unk70
  self.bodyParts[1] = addr self.unk14c
  self.bodyParts[2] = addr self.unk228
  self.bodyParts[3] = addr self.unk304
  self.bodyParts[4] = addr self.unk3e0
  self.bodyParts[5] = addr self.unk4bc
  self.bodyParts[6] = addr self.unk598
  self.bodyLayers[0] = addr self.unk674
  self.bodyLayers[1] = addr self.unk750
  self.bodyLayers[2] = addr self.unk82c
  for i in 0 ..< 7:
    self.registerParts(self.bodyParts[i][])
    discard self.bodyParts[i][].load(geometry, "bodyPart_" & $i, nil)
  for i in 0 ..< 3:
    self.registerParts(self.bodyLayers[i][])
    discard self.bodyLayers[i][].load(geometry, "bodyLayer_" & $i, nil)
    self.bodyLayers[i][].material = addr self.silverfishLayersMaterial

proc render(self: SilverfishModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "silverfishmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  for i in 0 ..< 7:
    self.bodyParts[i][].render(self, scale, false)
  for i in 0 ..< 3:
    self.bodyLayers[i][].render(self, scale, false)

proc setupAnim(self: SilverfishModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "silverfishmodel_setupAnim".} =
  let f14 = bob * 0.9'f32
  let pi = Math.PI
  let ss = Math.mSinScale
  for i in 0 ..< 7:
    let i2 = if i < 2: 2 - i else: i - 2
    let f15 = (float32(i) * 0.15'f32 * pi + f14) * ss
    let part = self.bodyParts[i]
    part[].rot.y = float32(i2 + 1) * 0.05'f32 * pi * mthTable(ftoi(f15 + 16384.0'f32))
    part[].pos.x = float32(i2) * 0.2'f32 * pi * mthTable(ftoi(f15))
  self.bodyLayers[0][].rot.y = self.bodyParts[2][].rot.y
  self.bodyLayers[1][].rot.y = self.bodyParts[4][].rot.y
  self.bodyLayers[1][].pos.x = self.bodyParts[4][].pos.x
  self.bodyLayers[2][].rot.y = self.bodyParts[1][].rot.y
  self.bodyLayers[2][].pos.x = self.bodyParts[1][].pos.x

proc destruct(self: SilverfishModel) {.impl: "silverfishmodel_destruct".} =
  destruct(self.unk82c)
  destruct(self.unk750)
  destruct(self.unk674)
  destruct(self.unk598)
  destruct(self.unk4bc)
  destruct(self.unk3e0)
  destruct(self.unk304)
  destruct(self.unk228)
  destruct(self.unk14c)
  destruct(self.unk70)
  destruct(self.silverfishLayersMaterial)
  destruct(self.defaultMaterial)
  Model_destruct(self)
