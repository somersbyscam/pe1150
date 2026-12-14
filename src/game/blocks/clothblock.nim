import api
import game/blocks/blockstypes

proc construct(self: ClothBlock, name: string, id: int32) {.impl: "clothblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xb)))

proc construct(self: ClothBlock, name: string, id: int32, a2: int32) {.impl: "clothblock_constructV2".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xb)))

proc getBlockDataForItemAuxValue(T: typedesc[ClothBlock], aux: int32): int32 {.impl: "clothblock_getBlockDataForItemAuxValue".} =
  0xf - int32(blockStateValue(Block.mWool.getBlockState(BlockStateBlockStates(0x18)), uint8(aux and 0xff)))

proc getSpawnResourcesAuxValue(self: ClothBlock, aux: uint8): uint8 {.impl: "clothblock_getSpawnResourcesAuxValue".} =
  aux

proc getMapColor(self: ClothBlock, region: BlockSource, pos: BlockPos): Color {.impl: "clothblock_getMapColor".} =
  let idx = blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), region.getData(pos))
  if idx < 0x10:
    return dyeMapColors[idx]
  Block_getMapColor(self, region, pos)

proc destruct(self: ClothBlock) {.impl: "clothblock_destruct".} =
  Block_destruct(self)
