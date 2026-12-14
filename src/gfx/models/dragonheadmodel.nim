import api
import gfxmodelstypes

proc construct(self: DragonHeadModel) {.impl: "dragonheadmodel_construct".} =
  construct(Model(self))
  self.animTime = 0.0'f32
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "dragon_head")
  construct(self.unk40, 0, 0, 256, 256)
  construct(self.unk11c, 0, 0, 256, 256)
  self.registerParts(self.unk40)
  self.registerParts(self.unk11c)
  self.activeMaterial = addr self.defaultMaterial
  discard self.unk40.addBoxMapTex(Vec3(x: -6.0'f32, y: -1.0'f32, z: -24.0'f32), Vec3(x: 12.0'f32, y: 5.0'f32, z: 16.0'f32), TextureOffset(x: 176, y: 44), 0.0'f32)
  discard self.unk40.addBoxMapTex(Vec3(x: -8.0'f32, y: -8.0'f32, z: -10.0'f32), Vec3(x: 16.0'f32, y: 16.0'f32, z: 16.0'f32), TextureOffset(x: 112, y: 30), 0.0'f32)
  self.unk40.mirror = true
  discard self.unk40.addBoxMapTex(Vec3(x: -5.0'f32, y: -12.0'f32, z: -4.0'f32), Vec3(x: 2.0'f32, y: 4.0'f32, z: 6.0'f32), TextureOffset(x: 0, y: 0), 0.0'f32)
  discard self.unk40.addBoxMapTex(Vec3(x: -5.0'f32, y: -3.0'f32, z: -22.0'f32), Vec3(x: 2.0'f32, y: 2.0'f32, z: 4.0'f32), TextureOffset(x: 112, y: 0), 0.0'f32)
  self.unk40.mirror = false
  discard self.unk40.addBoxMapTex(Vec3(x: 3.0'f32, y: -12.0'f32, z: -4.0'f32), Vec3(x: 2.0'f32, y: 4.0'f32, z: 6.0'f32), TextureOffset(x: 0, y: 0), 0.0'f32)
  discard self.unk40.addBoxMapTex(Vec3(x: 3.0'f32, y: -3.0'f32, z: -22.0'f32), Vec3(x: 2.0'f32, y: 2.0'f32, z: 4.0'f32), TextureOffset(x: 112, y: 0), 0.0'f32)
  self.unk11c.setPos(Vec3(x: 0.0'f32, y: 4.0'f32, z: -8.0'f32))
  discard self.unk11c.addBoxMapTex(Vec3(x: -6.0'f32, y: 0.0'f32, z: -16.0'f32), Vec3(x: 12.0'f32, y: 4.0'f32, z: 16.0'f32), TextureOffset(x: 176, y: 65), 0.0'f32)
  self.unk40.addChild(addr self.unk11c)

proc render(self: DragonHeadModel) {.impl: "dragonheadmodel_render".} =
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  let t5 = m.m[5] * 0.374375'f32
  let t6 = m.m[6] * 0.374375'f32
  let t7 = m.m[7] * 0.374375'f32
  m.m[12] = m.m[12] - m.m[4] * 0.374375'f32
  m.m[13] = m.m[13] - t5
  m.m[14] = m.m[14] - t6
  m.m[15] = m.m[15] - t7
  self.unk11c.rot.x = (mthTable(ftoi(self.animTime * 0.2'f32 * Math.PI * Math.mSinScale)) + 1.0'f32) * 0.2'f32
  self.render(0.046875'f32)
  destruct(mref)

proc render(self: DragonHeadModel, scale: float32) {.impl: "dragonheadmodel_renderV2".} =
  if self.activeMaterial != nil:
    self.unk40.material = self.activeMaterial
    self.unk40.render(self, scale, false)
    self.unk11c.material = self.activeMaterial
    self.unk11c.render(self, scale, false)

proc destruct(self: DragonHeadModel) {.impl: "dragonheadmodel_destruct".} =
  destruct(self.unk11c)
  destruct(self.unk40)
  destruct(self.defaultMaterial)
  Model_destruct(self)
