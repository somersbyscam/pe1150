import api
import gfxmodelstypes

proc tentacles(self: GhastModel): array[9, ptr ModelPart] =
  [addr self.unk118, addr self.unk1f4, addr self.unk2d0, addr self.unk3ac, addr self.unk488,
   addr self.unk564, addr self.unk640, addr self.unk71c, addr self.unk7f8]

proc construct(self: GhastModel, geometry: GeometryPtr) {.impl: "ghastmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "ghast")
  construct(self.body, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  construct(self.unk2d0, 0, 0, 64, 32)
  construct(self.unk3ac, 0, 0, 64, 32)
  construct(self.unk488, 0, 0, 64, 32)
  construct(self.unk564, 0, 0, 64, 32)
  construct(self.unk640, 0, 0, 64, 32)
  construct(self.unk71c, 0, 0, 64, 32)
  construct(self.unk7f8, 0, 0, 64, 32)
  self.registerParts(self.body)
  self.activeMaterial = addr self.defaultMaterial
  discard self.body.load(geometry, "body", nil)
  let tents = self.tentacles()
  for i in 0 ..< 9:
    discard tents[i][].load(geometry, "tentacles_" & $i, nil)
    self.registerParts(tents[i][])

proc render(self: GhastModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "ghastmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  var mref = MatrixStack.World.push()
  if self.young:
    let m = mref.deref()
    let ty = 24.0'f32 * scale
    for i in 0 .. 3:
      m.m[12 + i] = ty * m.m[4 + i] + m.m[12 + i]
  self.body.render(self, scale, false)
  let tents = self.tentacles()
  for i in 0 ..< 9:
    tents[i][].render(self, scale, false)
  destruct(mref)

proc setupAnim(self: GhastModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "ghastmodel_setupAnim".} =
  let f5 = bob * 0.3'f32
  let ss = Math.mSinScale
  let tents = self.tentacles()
  for i in 0 ..< 9:
    tents[i][].rot.x = mthTable(ftoi((float32(i) + f5) * ss)) * 0.2'f32 + 0.4'f32

proc destruct(self: GhastModel) {.impl: "ghastmodel_destruct".} =
  destruct(self.unk7f8)
  destruct(self.unk71c)
  destruct(self.unk640)
  destruct(self.unk564)
  destruct(self.unk488)
  destruct(self.unk3ac)
  destruct(self.unk2d0)
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.body)
  destruct(self.defaultMaterial)
  Model_destruct(self)
