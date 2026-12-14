import api
import gfxmodelstypes

proc cubes(self: LavaSlimeModel): array[8, ptr ModelPart] =
  [addr self.unk3c, addr self.unk118, addr self.unk1f4, addr self.unk2d0,
   addr self.unk3ac, addr self.unk488, addr self.unk564, addr self.unk640]

proc construct(self: LavaSlimeModel, geometry: GeometryPtr) {.impl: "lavaslimemodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "magma_cube")
  construct(self.unk3c, 0, 0, 64, 32)
  construct(self.unk118, 0, 0, 64, 32)
  construct(self.unk1f4, 0, 0, 64, 32)
  construct(self.unk2d0, 0, 0, 64, 32)
  construct(self.unk3ac, 0, 0, 64, 32)
  construct(self.unk488, 0, 0, 64, 32)
  construct(self.unk564, 0, 0, 64, 32)
  construct(self.unk640, 0, 0, 64, 32)
  construct(self.insideCube, 0, 0, 64, 32)
  let parts = self.cubes()
  for i in 0 ..< 8:
    discard parts[i][].load(geometry, "bodyCube_" & $i, nil)
    self.registerParts(parts[i][])
  self.activeMaterial = addr self.defaultMaterial
  discard self.insideCube.load(geometry, "insideCube", nil)
  self.registerParts(self.insideCube)

proc prepareMobModel(self: LavaSlimeModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "lavaslimemodel_prepareMobModel".} =
  let oldSquish = Slime(mob).getOldSquishValue()
  let squish = Slime(mob).getSquishValue()
  let f3 = (squish - oldSquish) * a + oldSquish

  let f4 = maxss(0.0'f32, f3)
  let f3b = 1.7'f32 * f4
  self.unk3c.pos.y = -6.8'f32 * f4
  self.unk118.pos.y = -5.1000004'f32 * f4
  self.unk1f4.pos.y = -3.4'f32 * f4
  self.unk2d0.pos.y = -1.7'f32 * f4
  self.unk3ac.pos.y = 0.0'f32
  self.unk488.pos.y = f3b
  self.unk564.pos.y = 3.4'f32 * f4
  self.unk640.pos.y = f4 * 5.1000004'f32

proc render(self: LavaSlimeModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "lavaslimemodel_render".} =
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  self.insideCube.render(self, scale, false)
  let parts = self.cubes()
  for i in 0 ..< 8:
    parts[i][].render(self, scale, false)

proc destruct(self: LavaSlimeModel) {.impl: "lavaslimemodel_destruct".} =
  destruct(self.insideCube)
  destruct(self.unk640)
  destruct(self.unk564)
  destruct(self.unk488)
  destruct(self.unk3ac)
  destruct(self.unk2d0)
  destruct(self.unk1f4)
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
