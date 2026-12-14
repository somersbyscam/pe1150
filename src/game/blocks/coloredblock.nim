import api
import game/blocks/blockstypes

proc construct(self: ColoredBlock, name: string, id: int32, material: Material) {.impl: "coloredblock_construct".} =
  construct(Block(self), name, id, material)

proc getSpawnResourcesAuxValue(self: ColoredBlock, aux: uint8): uint8 {.impl: "coloredblock_getSpawnResourcesAuxValue".} =
  aux

proc getBlockDataForItemAuxValue(T: typedesc[ColoredBlock], aux: int32): int32 {.impl: "coloredblock_getBlockDataForItemAuxValue".} =
  0xf - int32(blockStateValue(Block.mStainedClay.getBlockState(BlockStateBlockStates(0x18)), uint8(aux and 0xff)))

proc getItemAuxValueForBlockData(T: typedesc[ColoredBlock], aux: int32): int32 {.impl: "coloredblock_getItemAuxValueForBlockData".} =
  0xf - int32(blockStateValue(Block.mStainedClay.getBlockState(BlockStateBlockStates(0x18)), uint8(aux and 0xff)))

proc buildDescriptionName(self: ColoredBlock, aux: uint8): string {.impl: "coloredblock_buildDescriptionName".} =
  let v = blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  let idx = if v < 0x10: int(v) else: 0
  I18n.get(self.descriptionId & "." & dyeNames[idx] & ".name")

proc getMapColor(self: ColoredBlock, region: BlockSource, pos: BlockPos): Color {.impl: "coloredblock_getMapColor".} =
  let idx = blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), region.getData(pos))
  if idx < 0x10:
    return dyeMapColors[idx]
  Block_getMapColor(self, region, pos)

proc destruct(self: ColoredBlock) {.impl: "coloredblock_destruct".} =
  Block_destruct(self)
