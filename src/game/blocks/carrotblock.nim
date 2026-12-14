import api
import game/blocks/blockstypes

proc construct(self: CarrotBlock, name: string, id: int32) {.impl: "carrotblock_construct".} =
  construct(CropBlock(self), name, id)
  self.properties = BlockProperty(0x2000000)

proc getBaseSeed(self: CarrotBlock): Item {.impl: "carrotblock_getBaseSeed".} =
  Item.mCarrot

proc getBasePlantId(self: CarrotBlock): int32 {.impl: "carrotblock_getBasePlantId".} =
  int32(Item.mCarrot.id)

proc getVariant(self: CarrotBlock, aux: int32): int32 {.impl: "carrotblock_getVariant".} =
  if blockStateValue(self.getBlockState(BlockStateBlockStates(0x11)), uint8(aux and 0xff)) < uint32(BushBlock.MAX_GROWTH):
    return if aux != 6: aux shr 1 else: 2
  3

proc getResourceCount(self: CarrotBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "carrotblock_getResourceCount".} =
  if uint32(bonusLevel) + 1 != 0:
    return int32(random.genrand_int32() mod (uint32(bonusLevel) + 1) + 1)
  1

proc destruct(self: CarrotBlock) {.impl: "carrotblock_destruct".} =
  Block_destruct(self)
