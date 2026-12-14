import api
import game/blocks/blockstypes

proc construct(self: ConcreteBlock, name: string, id: int32) {.impl: "concreteblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))

proc construct(self: ConcreteBlock, name: string, id: int32, a2: int32) {.impl: "concreteblock_constructV2".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))

proc getBlockDataForItemAuxValue(T: typedesc[ConcreteBlock], aux: int32): int32 {.impl: "concreteblock_getBlockDataForItemAuxValue".} =
  0xf - int32(blockStateValue(Block.mConcrete.getBlockState(BlockStateBlockStates(0x18)), uint8(aux and 0xff)))

proc getSpawnResourcesAuxValue(self: ConcreteBlock, aux: uint8): uint8 {.impl: "concreteblock_getSpawnResourcesAuxValue".} =
  aux

proc getMapColor(self: ConcreteBlock, region: BlockSource, pos: BlockPos): Color {.impl: "concreteblock_getMapColor".} =
  let idx = blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), region.getData(pos))
  if idx < 0x10:
    return dyeMapColors[idx]
  Block_getMapColor(self, region, pos)

proc buildDescriptionName(self: ConcreteBlock, aux: uint8): string {.impl: "concreteblock_buildDescriptionName".} =
  let idx = 0xf - int(aux)
  let colorName = if idx >= 0 and idx < 16: DyePowderItem.COLOR_DESCS[idx] else: ""
  I18n.get(self.descriptionId & "." & colorName & ".name")

proc isValidAuxValue(self: ConcreteBlock, aux: int32): bool {.impl: "concreteblock_isValidAuxValue".} =
  uint32(aux) < 0x10

proc destruct(self: ConcreteBlock) {.impl: "concreteblock_destruct".} =
  Block_destruct(self)
