import api

proc construct(self: HugeMushroomBlock, name: string, id: int32, material: Material, mushroomType: HugeMushroomBlockType) {.impl: "hugemushroomblock_construct".} =
  construct(Block(self), name, id, material)
  self.mushroomType = mushroomType

proc getResource(self: HugeMushroomBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "hugemushroomblock_getResource".} =
  if int32(self.mushroomType) == 0: int32(Block.mBrownMushroom.blockId.value) else: int32(Block.mRedMushroom.blockId.value)

proc getResourceCount(self: HugeMushroomBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "hugemushroomblock_getResourceCount".} =
  let r = random.genrand_int32()
  let v = int32((r - 7'u32) + (r div 5'u32 and 0x3ffffffe'u32) * cast[uint32](-5'i32))
  if -1 < v: v else: 0

proc getSpawnResourcesAuxValue(self: HugeMushroomBlock, aux: uint8): uint8 {.impl: "hugemushroomblock_getSpawnResourcesAuxValue".} =
  14

proc destruct(self: HugeMushroomBlock) {.impl: "hugemushroomblock_destruct".} =
  Block_destruct(self)
