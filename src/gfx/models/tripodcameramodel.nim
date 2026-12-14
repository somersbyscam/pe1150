import api
import gfxmodelstypes

proc construct(self: TripodCameraModel, renderer: TripodCameraRenderer) {.impl: "tripodcameramodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "camera")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  construct(self.unk2d0, 0, 0, 64, 32)
  construct(self.unk3ac, 0, 0, 64, 32)
  self.renderer = renderer
  assignTexPart(self.unk3ac, 0, 0, 64, 32)
  self.unk3ac.addBox(Vec3(x: -4.0'f32, y: -4.0'f32, z: -6.0'f32), Vec3(x: 8.0'f32, y: 8.0'f32, z: 10.0'f32), 0.0'f32)
  self.unk3ac.pos.y = 0.0'f32
  self.registerParts(self.unk3ac)
  self.activeMaterial = addr self.defaultMaterial
  let legPos = Vec3(x: -1.0'f32, y: 0.0'f32, z: -1.0'f32)
  let legSize = Vec3(x: 1.0'f32, y: 22.0'f32, z: 1.0'f32)
  let legTex = TextureOffset(x: 36, y: 0)
  discard self.unk3c.addBoxMapTex(legPos, legSize, legTex, 0.0'f32)
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: self.unk3ac.pos.y + 3.0'f32, z: 0.0'f32))
  let pi = Math.PI
  let f5 = 0.1'f32 * pi
  self.unk3c.rot.x = f5
  discard self.unk118.addBoxMapTex(legPos, legSize, legTex, 0.0'f32)
  self.unk118.setPos(Vec3(x: 0.0'f32, y: self.unk3ac.pos.y + 3.0'f32, z: 0.0'f32))
  let f4 = pi * -0.1'f32
  self.unk118.rot.x = f4
  discard self.unk1f4.addBoxMapTex(legPos, legSize, legTex, 0.0'f32)
  self.unk1f4.setPos(Vec3(x: 0.0'f32, y: self.unk3ac.pos.y + 3.0'f32, z: 0.0'f32))
  self.unk1f4.rot.z = f5
  discard self.unk2d0.addBoxMapTex(legPos, legSize, legTex, 0.0'f32)
  self.unk2d0.setPos(Vec3(x: 0.0'f32, y: self.unk3ac.pos.y + 3.0'f32, z: 0.0'f32))
  self.unk2d0.rot.z = f4
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.registerParts(self.unk1f4)
  self.registerParts(self.unk2d0)

proc render(self: TripodCameraModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "tripodcameramodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  var mref = MatrixStack.World.push()
  self.unk3c.render(self, scale, false)
  self.unk118.render(self, scale, false)
  self.unk1f4.render(self, scale, false)
  self.unk2d0.render(self, scale, false)
  let camera = TripodCamera(entity)
  if camera.activated and camera.countdown < 60 and ((camera.countdown div 5) and 1) == 0:
    self.renderer.setupColorOverlay(entity, Color.WHITE, time)
  self.unk3ac.render(self, scale, false)
  destruct(mref)

proc destruct(self: TripodCameraModel) {.impl: "tripodcameramodel_destruct".} =
  destruct(self.unk3ac)
  destruct(self.unk2d0)
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
