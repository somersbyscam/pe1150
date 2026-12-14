import api

proc construct(self: ClayBlock, name: string, id: int32) {.impl: "clayblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x17)))

proc getResource(self: ClayBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "clayblock_getResource".} =
  int32(Item.mClay.id)

proc getResourceCount(self: ClayBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "clayblock_getResourceCount".} =
  4

proc destruct(self: ClayBlock) {.impl: "clayblock_destruct".} =
  Block_destruct(self)
