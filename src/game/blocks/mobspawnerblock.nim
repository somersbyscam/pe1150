import api

proc construct(self: MobSpawnerBlock, name: string, id: int32) {.impl: "mobspawnerblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(3)))
  self.blockEntityType = BlockEntityType(5)
  let s = Block.SIZE_OFFSET
  Block_setVisualShape(self, Vec3(x: s, y: s, z: s), Vec3(x: Vec3.ONE.x - s, y: Vec3.ONE.y - s, z: Vec3.ONE.z - s))
  self.renderLayer = BlockRenderLayer(6)
  Block.mLightEmission[id] = Brightness(value: 3)
  self.properties = BlockProperty(0x1200000)

proc getResourceCount(self: MobSpawnerBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "mobspawnerblock_getResourceCount".} =
  0

proc getExperienceDrop(self: MobSpawnerBlock, a0: var Random): int32 {.impl: "mobspawnerblock_getExperienceDrop".} =
  int32(a0.genrand_int32() mod 0x1c + 0xf)

proc canBeSilkTouched(self: MobSpawnerBlock): bool {.impl: "mobspawnerblock_canBeSilkTouched".} =
  false

proc isInteractiveBlock(self: MobSpawnerBlock): bool {.impl: "mobspawnerblock_isInteractiveBlock".} =
  true

proc destruct(self: MobSpawnerBlock) {.impl: "mobspawnerblock_destruct".} =
  Block_destruct(self)
