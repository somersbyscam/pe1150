import api
import gfxmodelstypes
import gamemath

proc construct(self: BlazeModel, geometry: GeometryPtr) {.impl: "blazemodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "blaze_head")
  self.blazeBodyMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "blaze_body")
  construct(self.unk48, 0, 0, 64, 32)
  construct(self.unk124, 0, 0, 64, 32)
  construct(self.unk200, 0, 0, 64, 32)
  construct(self.unk2dc, 0, 0, 64, 32)
  construct(self.unk3b8, 0, 0, 64, 32)
  construct(self.unk494, 0, 0, 64, 32)
  construct(self.unk570, 0, 0, 64, 32)
  construct(self.unk64c, 0, 0, 64, 32)
  construct(self.unk728, 0, 0, 64, 32)
  construct(self.unk804, 0, 0, 64, 32)
  construct(self.unk8e0, 0, 0, 64, 32)
  construct(self.unk9bc, 0, 0, 64, 32)
  construct(self.head, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  var rods = [addr self.unk48, addr self.unk124, addr self.unk200, addr self.unk2dc,
    addr self.unk3b8, addr self.unk494, addr self.unk570, addr self.unk64c,
    addr self.unk728, addr self.unk804, addr self.unk8e0, addr self.unk9bc]
  for i in 0 ..< 12:
    discard rods[i][].load(geometry, "upperBodyParts" & $i, nil)
    self.registerParts(rods[i][])
  discard self.head.load(geometry, "head", nil)
  self.head.material = addr self.blazeBodyMaterial
  self.registerParts(self.head)

proc render(self: BlazeModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "blazemodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.head.render(self, scale, false)
  self.unk48.render(self, scale, false)
  self.unk124.render(self, scale, false)
  self.unk200.render(self, scale, false)
  self.unk2dc.render(self, scale, false)
  self.unk3b8.render(self, scale, false)
  self.unk494.render(self, scale, false)
  self.unk570.render(self, scale, false)
  self.unk64c.render(self, scale, false)
  self.unk728.render(self, scale, false)
  self.unk804.render(self, scale, false)
  self.unk8e0.render(self, scale, false)
  self.unk9bc.render(self, scale, false)

proc setupAnim(self: BlazeModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "blazemodel_setupAnim".} =
  template t(x: float32): float32 = mthTable(ftoi(x))
  let k16 = 16384.0'f32
  let ss = Math.mSinScale
  let pi = Math.PI
  let f10 = 0.25'f32 * ss
  self.unk48.pos.y = t(bob * f10 + k16) + -2.0'f32
  let f7 = 0.05'f32 * bob
  var f23 = -0.1'f32 * bob
  let f11 = (f23 + 0.5'f32) * ss * pi
  let f14 = (1.0'f32 + f23) * ss * pi
  let f24 = (f23 + 1.5'f32) * ss * pi
  let f15 = 0.03'f32 * bob
  let f17 = (0.75'f32 + f15) * ss * pi
  let f18 = (1.25'f32 + f15) * ss * pi
  let f16 = (f15 + 1.75'f32) * ss * pi
  let f19 = (0.15'f32 - f7) * ss * pi
  let f20 = (0.65'f32 - f7) * ss * pi
  let f21 = (1.15'f32 - f7) * ss * pi
  let f12 = (1.65'f32 - f7) * ss * pi
  let f22 = yRot * 0.0055555557'f32
  let f13 = 0.0055555557'f32 * xRot
  f23 = f23 * (pi * ss)
  self.unk48.pos.x = t(f23 + k16) * 9.0'f32
  self.unk48.pos.z = t(f23) * 9.0'f32
  self.unk124.pos.y = t((bob + 2.0'f32) * f10 + k16) + -2.0'f32
  self.unk124.pos.x = t(f11 + k16) * 9.0'f32
  self.unk124.pos.z = t(f11) * 9.0'f32
  self.unk200.pos.y = t((4.0'f32 + bob) * f10 + k16) + -2.0'f32
  self.unk200.pos.x = t(f14 + k16) * 9.0'f32
  self.unk200.pos.z = t(f14) * 9.0'f32
  self.unk2dc.pos.y = -2.0'f32 + t((6.0'f32 + bob) * f10 + k16)
  self.unk2dc.pos.x = t(f24 + k16) * 9.0'f32
  self.unk2dc.pos.z = 9.0'f32 * t(f24)
  self.unk3b8.pos.y = t((8.0'f32 + bob) * f10 + k16) + 2.0'f32
  let f8 = (0.25'f32 + f15) * (pi * ss)
  self.unk3b8.pos.x = t(f8 + k16) * 7.0'f32
  self.unk3b8.pos.z = t(f8) * 7.0'f32
  self.unk494.pos.y = t((10.0'f32 + bob) * f10 + k16) + 2.0'f32
  self.unk494.pos.x = t(f17 + k16) * 7.0'f32
  self.unk494.pos.z = t(f17) * 7.0'f32
  let f12b = 12.0'f32 + bob
  self.unk570.pos.y = t(f12b * f10 + k16) + 2.0'f32
  self.unk570.pos.x = t(f18 + k16) * 7.0'f32
  self.unk570.pos.z = t(f18) * 7.0'f32
  self.unk64c.pos.y = 2.0'f32 + t((14.0'f32 + bob) * f10 + k16)
  self.unk64c.pos.x = t(f16 + k16) * 7.0'f32
  self.unk64c.pos.z = 7.0'f32 * t(f16)
  let f9 = 0.5'f32 * ss
  self.unk728.pos.y = t(f12b * f9 + k16) + 11.0'f32
  self.unk728.pos.x = t(f19 + k16) * 5.0'f32
  self.unk728.pos.z = t(f19) * 5.0'f32
  self.unk804.pos.y = t((13.5'f32 + bob) * f9 + k16) + 11.0'f32
  self.unk804.pos.x = t(f20 + k16) * 5.0'f32
  self.unk804.pos.z = t(f20) * 5.0'f32
  self.unk8e0.pos.y = t((15.0'f32 + bob) * f9 + k16) + 11.0'f32
  self.unk8e0.pos.x = t(f21 + k16) * 5.0'f32
  self.unk8e0.pos.z = t(f21) * 5.0'f32
  self.unk9bc.pos.y = 11.0'f32 + t((bob + 16.5'f32) * f9 + k16)
  self.unk9bc.pos.x = t(k16 + f12) * 5.0'f32
  self.unk9bc.pos.z = 5.0'f32 * t(f12)
  self.head.rot.y = f22 * pi
  self.head.rot.x = f13 * pi

proc modelVersion(T: typedesc[BlazeModel]): int32 {.impl: "blazemodel_modelVersion".} =
  8

proc destruct(self: BlazeModel) {.impl: "blazemodel_destruct".} =
  destruct(self.head)
  destruct(self.unk9bc)
  destruct(self.unk8e0)
  destruct(self.unk804)
  destruct(self.unk728)
  destruct(self.unk64c)
  destruct(self.unk570)
  destruct(self.unk494)
  destruct(self.unk3b8)
  destruct(self.unk2dc)
  destruct(self.unk200)
  destruct(self.unk124)
  destruct(self.unk48)
  destruct(self.blazeBodyMaterial)
  destruct(self.defaultMaterial)
  Model_destruct(self)
