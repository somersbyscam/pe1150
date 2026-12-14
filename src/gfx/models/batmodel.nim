import api
import gfxmodelstypes

proc construct(self: BatModel, geometry: GeometryPtr) {.impl: "batmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "bat")
  construct(self.head, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.rightWing, 0, 0, 64, 32)
  construct(self.leftWing, 0, 0, 64, 32)
  construct(self.rightWingTip, 0, 0, 64, 32)
  construct(self.leftWingTip, 0, 0, 64, 32)
  construct(self.rightEar, 0, 0, 64, 32)
  construct(self.leftEar, 0, 0, 64, 32)
  self.registerParts(self.head)
  self.registerParts(self.body)
  self.registerParts(self.rightWing)
  self.registerParts(self.leftWing)
  self.registerParts(self.rightWingTip)
  self.registerParts(self.leftWingTip)
  self.registerParts(self.rightEar)
  self.registerParts(self.leftEar)
  self.activeMaterial = addr self.defaultMaterial
  discard self.head.load(geometry, "head", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.rightWing.load(geometry, "rightWing", nil)
  discard self.leftWing.load(geometry, "leftWing", nil)
  discard self.rightWingTip.load(geometry, "rightWingTip", nil)
  discard self.leftWingTip.load(geometry, "leftWingTip", nil)
  discard self.rightEar.load(geometry, "rightEar", addr self.head)
  discard self.leftEar.load(geometry, "leftEar", addr self.head)
  self.body.addChild(addr self.rightWing)
  self.body.addChild(addr self.leftWing)
  self.rightWing.addChild(addr self.rightWingTip)
  self.leftWing.addChild(addr self.leftWingTip)

proc render(self: BatModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "batmodel_render".} =
  let resting = entity.isResting()
  let pi = Math.PI
  var k = 1.0'f32 / (180.0'f32 / pi)
  self.head.rot.x = xRot * k
  k = k * yRot
  var f5: float32
  var f6: float32
  if not resting:
    self.head.rot.y = k
    self.head.rot.z = 0.0'f32
    self.head.setPos(Vec3())
    self.rightWing.setPos(Vec3())
    self.leftWing.setPos(Vec3())
    let ss = Math.mSinScale
    self.body.rot.x = mthTable(ftoi(0.1'f32 * bob * ss + 16384.0'f32)) * 0.15'f32 + pi * 0.25'f32
    self.body.rot.y = 0.0'f32
    f6 = pi * mthTable(ftoi(bob * 1.3'f32 * ss + 16384.0'f32))
    f5 = 0.25'f32 * f6
    self.rightWing.rot.y = f5
    self.rightWingTip.rot.y = 0.125'f32 * f6
    f6 = f6 * -0.125'f32
  else:
    self.head.rot.y = pi - k
    self.head.rot.z = pi
    self.head.setPos(Vec3(x: 0.0'f32, y: -2.0'f32, z: 0.0'f32))
    self.rightWing.setPos(Vec3(x: -3.0'f32, y: 0.0'f32, z: 3.0'f32))
    self.leftWing.setPos(Vec3(x: 3.0'f32, y: 0.0'f32, z: 3.0'f32))
    self.body.rot.x = pi
    let f4 = -0.05'f32 * pi
    self.rightWing.rot.x = f4
    f5 = -0.4'f32 * pi
    self.rightWing.rot.y = f5
    f6 = pi * -0.55'f32
    self.rightWingTip.rot.y = f6
    self.leftWing.rot.x = f4
    f6 = -f6
  self.leftWing.rot.y = -f5
  self.leftWingTip.rot.y = f6
  self.head.render(self, scale, false)
  self.body.render(self, scale, false)

proc destruct(self: BatModel) {.impl: "batmodel_destruct".} =
  destruct(self.leftEar)
  destruct(self.rightEar)
  destruct(self.leftWingTip)
  destruct(self.rightWingTip)
  destruct(self.leftWing)
  destruct(self.rightWing)
  destruct(self.body)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
