import api

proc construct(self: SeaLanternBlock, name: string, id: int32) {.impl: "sealanternblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x10)))
  self.mapColor = Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32)

proc canBeSilkTouched(self: SeaLanternBlock): bool {.impl: "sealanternblock_canBeSilkTouched".} =
  true

proc getResourceCount(self: SeaLanternBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "sealanternblock_getResourceCount".} =
  int32((a0.genrand_int32() and 1'u32) or 2'u32)

proc getResource(self: SeaLanternBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "sealanternblock_getResource".} =
  int32(Item.mPrismarineCrystals.id)

proc getSpawnResourcesAuxValue(self: SeaLanternBlock, aux: uint8): uint8 {.impl: "sealanternblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc buildDescriptionName(self: SeaLanternBlock, aux: uint8): string {.impl: "sealanternblock_buildDescriptionName".} =
  var s = self.descriptionId
  s.add ".name"
  I18n.get(s)

proc destruct(self: SeaLanternBlock) {.impl: "sealanternblock_destruct".} =
  Block_destruct(self)
