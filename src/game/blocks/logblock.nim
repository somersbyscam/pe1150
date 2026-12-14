import api
import game/blocks/blockstypes

proc construct(self: LogBlock, name: string, id: int32) {.impl: "logblock_construct".} =
  construct(RotatedPillarBlock(self), name, id, Material.getMaterial(MaterialType(2)))

proc getResourceCount(self: LogBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "logblock_getResourceCount".} =
  1

proc onRemove(self: LogBlock, region: BlockSource, pos: BlockPos) {.impl: "logblock_onRemove".} =
  LeafBlock.runDecay(region, pos, 4)
  Block_onRemove(self, region, pos)

proc getSpawnResourcesAuxValue(self: LogBlock, aux: uint8): uint8 {.impl: "logblock_getSpawnResourcesAuxValue".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  uint8((blockStateValue(st, aux) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)

proc destruct(self: LogBlock) {.impl: "logblock_destruct".} =
  Block_destruct(self)
