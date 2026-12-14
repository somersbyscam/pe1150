import api
import gfxmodelstypes

proc construct(self: EndermiteModel) {.impl: "endermitemodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "endermite")
  construct(self.unk58, 0, 0, 64, 32)
  construct(self.unk134, 0, 5, 64, 32)
  construct(self.unk210, 0, 14, 64, 32)
  construct(self.unk2ec, 0, 18, 64, 32)
  construct(self.unk3c8, 0, 0, 64, 32)
  construct(self.unk4a4, 0, 0, 64, 32)
  construct(self.unk580, 0, 0, 64, 32)
  construct(self.unk65c, 0, 0, 64, 32)
  construct(self.unk738, 0, 0, 64, 32)
  construct(self.unk814, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  self.bodyParts[0] = addr self.unk58
  self.bodyParts[1] = addr self.unk134
  self.bodyParts[2] = addr self.unk210
  self.bodyParts[3] = addr self.unk2ec

  const sizes = [[4'i32, 3, 2], [6'i32, 4, 5], [3'i32, 3, 1], [1'i32, 2, 1]]
  var placement = -3.5'f32
  for i in 0 ..< 4:
    self.registerParts(self.bodyParts[i][])
    let sx = float32(sizes[i][0])
    let sy = sizes[i][1]
    let sz = sizes[i][2]
    self.bodyParts[i][].addBox(Vec3(x: sx * -0.5'f32, y: 0.0'f32, z: float32(sz) * -0.5'f32),
      Vec3(x: sx, y: float32(sy), z: float32(sz)), 0.0'f32)
    self.bodyParts[i][].setPos(Vec3(x: 0.0'f32, y: float32(24 - sy), z: placement))
    self.placement[i] = placement
    if i < 3:
      placement = placement + float32(sz + sizes[i + 1][2]) * 0.5'f32

proc render(self: EndermiteModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "endermitemodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  for i in 0 ..< 4:
    self.bodyParts[i][].render(self, scale, false)

proc setupAnim(self: EndermiteModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "endermitemodel_setupAnim".} =
  let f7 = bob * 0.9'f32
  let pi = Math.PI
  let ss = Math.mSinScale
  var f8 = 0.15'f32 * pi
  let p0 = self.bodyParts[0]
  p0[].rot.y = mthTable(ftoi(f7 * ss + 16384.0'f32)) * f8
  p0[].pos.x = 0.4'f32 * pi * mthTable(ftoi(f7 * ss))
  f8 = (f8 + f7) * ss
  let f9 = 0.1'f32 * pi
  let p1 = self.bodyParts[1]
  p1[].rot.y = mthTable(ftoi(f8 + 16384.0'f32)) * f9
  let f10 = 0.2'f32 * pi
  p1[].pos.x = mthTable(ftoi(f8)) * f10
  let p2 = self.bodyParts[2]
  p2[].rot.y = 0.05'f32 * pi * mthTable(ftoi((0.3'f32 * pi + f7) * ss + 16384.0'f32))
  p2[].pos.x = 0.0'f32
  let f6 = (pi * 0.45000002'f32 + f7) * ss
  let p3 = self.bodyParts[3]
  p3[].rot.y = f9 * mthTable(ftoi(16384.0'f32 + f6))
  p3[].pos.x = f10 * mthTable(ftoi(f6))

proc destruct(self: EndermiteModel) {.impl: "endermitemodel_destruct".} =
  destruct(self.unk814)
  destruct(self.unk738)
  destruct(self.unk65c)
  destruct(self.unk580)
  destruct(self.unk4a4)
  destruct(self.unk3c8)
  destruct(self.unk2ec)
  destruct(self.unk210)
  destruct(self.unk134)
  destruct(self.unk58)
  destruct(self.defaultMaterial)
  Model_destruct(self)
