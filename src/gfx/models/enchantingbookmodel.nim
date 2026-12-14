import api
import gfxmodelstypes

proc construct(self: EnchantingBookModel) {.impl: "enchantingbookmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "enchanting_table_book")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  construct(self.unk2d0, 0, 0, 64, 32)
  construct(self.unk3ac, 0, 0, 64, 32)
  construct(self.unk488, 0, 0, 64, 32)
  construct(self.unk564, 0, 0, 64, 32)
  assignTexPart(self.unk3c, 0, 0, 64, 32)
  assignTexPart(self.unk118, 16, 0, 64, 32)
  assignTexPart(self.unk1f4, 0, 10, 64, 32)
  assignTexPart(self.unk2d0, 12, 10, 64, 32)
  assignTexPart(self.unk3ac, 24, 10, 64, 32)
  assignTexPart(self.unk488, 24, 10, 64, 32)
  assignTexPart(self.unk564, 12, 0, 64, 32)
  self.unk3c.addBox(Vec3(x: -6.0'f32, y: -5.0'f32, z: 0.0'f32), Vec3(x: 6.0'f32, y: 10.0'f32, z: 0.0'f32), 0.0'f32)
  self.unk118.addBox(Vec3(x: 0.0'f32, y: -5.0'f32, z: 0.0'f32), Vec3(x: 6.0'f32, y: 10.0'f32, z: 0.0'f32), 0.0'f32)
  self.unk1f4.addBox(Vec3(x: 0.0'f32, y: -4.0'f32, z: -0.99'f32), Vec3(x: 5.0'f32, y: 8.0'f32, z: 1.0'f32), 0.0'f32)
  self.unk2d0.addBox(Vec3(x: 0.0'f32, y: -4.0'f32, z: -0.01'f32), Vec3(x: 5.0'f32, y: 8.0'f32, z: 1.0'f32), 0.0'f32)
  self.unk3ac.addBox(Vec3(x: 0.0'f32, y: -4.0'f32, z: 0.0'f32), Vec3(x: 5.0'f32, y: 8.0'f32, z: 0.0'f32), 0.0'f32)
  self.unk488.addBox(Vec3(x: 0.0'f32, y: -4.0'f32, z: 0.0'f32), Vec3(x: 5.0'f32, y: 8.0'f32, z: 0.0'f32), 0.0'f32)
  self.unk564.addBox(Vec3(x: -1.0'f32, y: -5.0'f32, z: 0.0'f32), Vec3(x: 2.0'f32, y: 10.0'f32, z: 0.0'f32), 0.0'f32)
  self.unk3c.setPos(Vec3(x: 0.0'f32, y: 0.0'f32, z: -1.0'f32))
  self.unk118.setPos(Vec3(x: 0.0'f32, y: 0.0'f32, z: 1.0'f32))
  self.unk564.rot.y = Math.PI * 0.5'f32
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.registerParts(self.unk1f4)
  self.registerParts(self.unk2d0)
  self.registerParts(self.unk3ac)
  self.registerParts(self.unk488)
  self.registerParts(self.unk564)
  self.activeMaterial = addr self.defaultMaterial

proc render(self: EnchantingBookModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "enchantingbookmodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.unk3c.render(self, scale, false)
  self.unk118.render(self, scale, false)
  self.unk1f4.render(self, scale, false)
  self.unk2d0.render(self, scale, false)
  self.unk3ac.render(self, scale, false)
  self.unk488.render(self, scale, false)
  self.unk564.render(self, scale, false)

proc render(self: EnchantingBookModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "enchantingbookmodel_renderV2".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.unk3c.render(self, scale, false)
  self.unk118.render(self, scale, false)
  self.unk1f4.render(self, scale, false)
  self.unk2d0.render(self, scale, false)
  self.unk3ac.render(self, scale, false)
  self.unk488.render(self, scale, false)
  self.unk564.render(self, scale, false)

proc setupAnim(self: EnchantingBookModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "enchantingbookmodel_setupAnim".} =
  let ss = Math.mSinScale
  let f3 = (mthTable(ftoi(time * 0.02'f32 * ss)) * 0.1'f32 + 1.25'f32) * yRot
  self.unk3c.rot.y = Math.PI + f3
  self.unk118.rot.y = -f3
  self.unk1f4.rot.y = f3
  self.unk2d0.rot.y = -f3
  self.unk3ac.rot.y = f3 - r * (f3 + f3)
  self.unk488.rot.y = f3 - (f3 + f3) * bob
  let u4 = ftoi(ss * f3)
  self.unk1f4.pos.x = mthTable(u4)
  self.unk2d0.pos.x = mthTable(u4)
  self.unk3ac.pos.x = mthTable(u4)
  self.unk488.pos.x = mthTable(u4)

proc destruct(self: EnchantingBookModel) {.impl: "enchantingbookmodel_destruct".} =
  destruct(self.unk564)
  destruct(self.unk488)
  destruct(self.unk3ac)
  destruct(self.unk2d0)
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
