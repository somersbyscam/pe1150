import api
import gfxmodelstypes

proc construct(self: BedModel) {.impl: "bedmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "bed")
  construct(self.unk3c, 0, 0, 64, 64)
  construct(self.unk118, 0, 44, 64, 64)
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.activeMaterial = addr self.defaultMaterial
  self.unk3c.addBox(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 16.0'f32, y: 32.0'f32, z: 6.0'f32), 0.0'f32)
  discard self.unk3c.addBoxMapTex(Vec3(x: 3.0'f32, y: 31.0'f32, z: 6.0'f32), Vec3(x: 10.0'f32, y: 1.0'f32, z: 3.0'f32), TextureOffset(x: 38, y: 2), 0.0'f32)
  discard self.unk3c.addBoxMapTex(Vec3(x: 3.0'f32, y: 0.0'f32, z: 6.0'f32), Vec3(x: 10.0'f32, y: 1.0'f32, z: 3.0'f32), TextureOffset(x: 38, y: 38), 0.0'f32)
  discard self.unk3c.addBoxMapTex(Vec3(x: 15.0'f32, y: 3.0'f32, z: 6.0'f32), Vec3(x: 1.0'f32, y: 26.0'f32, z: 3.0'f32), TextureOffset(x: 52, y: 6), 0.0'f32)
  discard self.unk3c.addBoxMapTex(Vec3(x: 0.0'f32, y: 3.0'f32, z: 6.0'f32), Vec3(x: 1.0'f32, y: 26.0'f32, z: 3.0'f32), TextureOffset(x: 44, y: 6), 0.0'f32)
  discard self.unk118.addBoxMapTex(Vec3(x: 0.0'f32, y: 0.0'f32, z: 6.0'f32), Vec3(x: 3.0'f32, y: 3.0'f32, z: 3.0'f32), TextureOffset(x: 0, y: 44), 0.0'f32)
  discard self.unk118.addBoxMapTex(Vec3(x: 13.0'f32, y: 0.0'f32, z: 6.0'f32), Vec3(x: 3.0'f32, y: 3.0'f32, z: 3.0'f32), TextureOffset(x: 12, y: 44), 0.0'f32)
  discard self.unk118.addBoxMapTex(Vec3(x: 0.0'f32, y: 29.0'f32, z: 6.0'f32), Vec3(x: 3.0'f32, y: 3.0'f32, z: 3.0'f32), TextureOffset(x: 0, y: 38), 0.0'f32)
  discard self.unk118.addBoxMapTex(Vec3(x: 13.0'f32, y: 29.0'f32, z: 6.0'f32), Vec3(x: 3.0'f32, y: 3.0'f32, z: 3.0'f32), TextureOffset(x: 12, y: 38), 0.0'f32)

proc render(self: BedModel) {.impl: "bedmodel_render".} =
  var mref = MatrixStack.World.push()
  self.unk3c.render(self, 0.0625'f32, false)
  self.unk118.render(self, 0.0625'f32, false)
  destruct(mref)

proc destruct(self: BedModel) {.impl: "bedmodel_destruct".} =
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
