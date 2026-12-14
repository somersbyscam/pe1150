import api
import gfxmodelstypes
import gamemath

proc paddleParts(part: var ModelPart, texY: int32, x: float32) =
  construct(part, 62, texY, 128, 64)
  part.addBox(Vec3(x: -1.0'f32, y: 0.0'f32, z: -5.0'f32), Vec3(x: 2.0'f32, y: 2.0'f32, z: 18.0'f32), 0.0'f32)
  part.addBox(Vec3(x: x, y: -3.0'f32, z: 8.0'f32), Vec3(x: 1.0'f32, y: 6.0'f32, z: 7.0'f32), 0.0'f32)

proc construct(self: BoatModel) {.impl: "boatmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "boat")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  construct(self.unk2d0, 0, 0, 64, 32)
  construct(self.unk3ac, 0, 0, 64, 32)
  construct(self.unk488, 0, 0, 64, 32)
  construct(self.unk564, 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  assignTexPart(self.unk3c, 0, 0, 128, 64)
  assignTexPart(self.unk118, 0, 19, 128, 64)
  assignTexPart(self.unk1f4, 0, 27, 128, 64)
  assignTexPart(self.unk2d0, 0, 35, 128, 64)
  assignTexPart(self.unk3ac, 0, 43, 128, 64)
  self.unk3c.addBox(Vec3(x: -14.0'f32, y: -9.0'f32, z: -3.0'f32), Vec3(x: 28.0'f32, y: 16.0'f32, z: 3.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: 3.0'f32, z: 1.0'f32))
  self.unk118.addBox(Vec3(x: -13.0'f32, y: -7.0'f32, z: -1.0'f32), Vec3(x: 18.0'f32, y: 6.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk118.setPos(Vec3(x: -15.0'f32, y: 4.0'f32, z: 4.0'f32))
  self.unk1f4.addBox(Vec3(x: -8.0'f32, y: -7.0'f32, z: -1.0'f32), Vec3(x: 16.0'f32, y: 6.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk1f4.setPos(Vec3(x: 15.0'f32, y: 4.0'f32, z: 0.0'f32))
  self.unk2d0.addBox(Vec3(x: -14.0'f32, y: -7.0'f32, z: -1.0'f32), Vec3(x: 28.0'f32, y: 6.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk2d0.setPos(Vec3(x: 0.0'f32, y: 4.0'f32, z: -9.0'f32))
  self.unk3ac.addBox(Vec3(x: -14.0'f32, y: -7.0'f32, z: -1.0'f32), Vec3(x: 28.0'f32, y: 6.0'f32, z: 2.0'f32), 0.0'f32)
  self.unk3ac.setPos(Vec3(x: 0.0'f32, y: 4.0'f32, z: 9.0'f32))
  var pi = Math.PI
  let half = 0.5'f32 * pi
  self.unk3c.rot.x = half
  self.unk118.rot.y = 1.5'f32 * pi
  self.unk1f4.rot.y = half
  self.unk2d0.rot.y = pi
  var left: ModelPart
  paddleParts(left, 0, -0.999'f32)
  discard self.unk488.assign(left)
  destruct(left)
  self.unk488.setPos(Vec3(x: 3.0'f32, y: -5.0'f32, z: 9.0'f32))
  var right: ModelPart
  paddleParts(right, 20, 0.001'f32)
  discard self.unk564.assign(right)
  destruct(right)
  self.unk564.setPos(Vec3(x: 3.0'f32, y: -5.0'f32, z: -9.0'f32))
  self.unk564.rot.y = pi
  pi = pi * 0.0625'f32
  self.unk564.rot.z = pi
  self.unk488.rot.z = pi
  self.registerParts(self.unk488)
  self.registerParts(self.unk564)
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.registerParts(self.unk1f4)
  self.registerParts(self.unk2d0)
  self.registerParts(self.unk3ac)

proc makePaddle(T: typedesc[BoatModel], left: bool): ModelPart {.impl: "boatmodel_makePaddle".} =
  paddleParts(result, (if left: 0'i32 else: 20'i32), (if left: -0.999'f32 else: 0.001'f32))

proc render(self: BoatModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "boatmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.unk3c.render(self, scale, false)
  self.unk118.render(self, scale, false)
  self.unk1f4.render(self, scale, false)
  self.unk2d0.render(self, scale, false)
  self.unk3ac.render(self, scale, false)
  var row = Boat(entity).getRowingTime(Side(0), time)
  let f8 = 20.0'f32
  var f5 = row * 20.0'f32
  let pi = Math.PI
  let f4 = 0.33333334'f32 * pi
  var f7 = sin(f5)
  let f2 = 1.0'f32
  let f6 = 0.125'f32 * pi
  self.unk488.rot.x = (1.0'f32 - f7) * f6 - f4
  f7 = 0.25'f32 * pi
  f5 = sin(f2 - f5)
  self.unk488.rot.y = (f5 + f2) * f7 - f7
  self.unk488.render(self, scale, false)
  row = Boat(entity).getRowingTime(Side(1), time)
  f5 = sin(f8 * row)
  self.unk564.rot.x = (f2 - f5) * f6 - f4
  let f8b = sin(f8 * row - f2)
  self.unk564.rot.y = pi * 1.25'f32 + (f8b - f2) * f7
  self.unk564.render(self, scale, false)

proc animatePaddle(self: BoatModel, boat: Boat, side: Side, a2: float32, a3: float32) {.impl: "boatmodel_animatePaddle".} =
  let f5 = boat.getRowingTime(side, a3) * 20.0'f32
  let paddle = if int32(side) == 0: addr self.unk488 else: addr self.unk564
  let pi = Math.PI
  var f6 = -0.33333334'f32 * pi
  let f7 = sin(f5)
  let f2 = 1.0'f32
  paddle.rot.x = -0.125'f32 * pi * (f7 - 1.0'f32) + f6
  f6 = 0.25'f32 * pi
  let s = sin(f2 - f5)
  f6 = (f2 + s) * f6 - f6
  if int32(side) == 1:
    f6 = pi - f6
  paddle.rot.y = f6
  paddle[].render(self, a2, false)

proc setupAnim(self: BoatModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "boatmodel_setupAnim".} =
  discard

proc destruct(self: BoatModel) {.impl: "boatmodel_destruct".} =
  destruct(self.unk564)
  destruct(self.unk488)
  destruct(self.unk3ac)
  destruct(self.unk2d0)
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
