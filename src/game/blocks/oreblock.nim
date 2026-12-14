import api

proc construct(self: OreBlock, name: string, id: int32) {.impl: "oreblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))

proc getResource(self: OreBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "oreblock_getResource".} =
  if self.isType(Block.mCoalOre):
    return int32(Item.mCoal.id)
  if self.isType(Block.mDiamondOre):
    return int32(Item.mDiamond.id)
  if self.isType(Block.mLapisOre):
    return int32(Item.mDye_powder.id)
  if self.isType(Block.mEmeraldOre):
    return int32(Item.mEmerald.id)
  if self.isType(Block.mQuartzOre):
    return int32(Item.mNetherQuartz.id)
  int32(self.blockId.value)

proc getResourceCount(self: OreBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "oreblock_getResourceCount".} =
  if a2 >= 1:
    let res = self.getResource(a0, a1, a2)
    if res != int32(self.blockId.value):
      var n = -1'i32
      let m = uint32(a2) + 2'u32
      if m != 0:
        n = cast[int32](a0.genrand_int32() mod m) - 1
      if n < 0:
        n = 0
      return (n + 1) * self.getResourceCount(a0, a1, 0)
  if self.blockId.value == Block.mLapisOre.blockId.value:
    return int32(a0.genrand_int32() mod 5'u32) + 4
  1

proc getExperienceDrop(self: OreBlock, a0: var Random): int32 {.impl: "oreblock_getExperienceDrop".} =
  if self.isType(Block.mCoalOre):
    return int32(a0.genrand_int32() and 1'u32)
  if not self.isType(Block.mDiamondOre):
    if self.isType(Block.mLapisOre) or self.isType(Block.mQuartzOre):
      return int32(a0.genrand_int32() mod 3'u32) + 2
    if not self.isType(Block.mEmeraldOre):
      return 0
  int32(a0.genrand_int32() and 3'u32) + 3

proc getSpawnResourcesAuxValue(self: OreBlock, aux: uint8): uint8 {.impl: "oreblock_getSpawnResourcesAuxValue".} =
  uint8(self.isType(Block.mLapisOre)) shl 2

proc destruct(self: OreBlock) {.impl: "oreblock_destruct".} =
  Block_destruct(self)
