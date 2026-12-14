import api
import game/blocks/blockstypes

proc construct(self: GlassBlock, name: string, id: int32, material: Material, a3: bool) {.impl: "glassblock_construct".} =
  construct(HalfTransparentBlock(self), name, id, material, a3)
  self.renderLayer = BlockRenderLayer(9)
  self.setPushesOutItems(true)

proc getResourceCount(self: GlassBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "glassblock_getResourceCount".} =
  0

proc canProvideSupport(self: GlassBlock, region: BlockSource, pos: BlockPos, face: int8, supportType: BlockSupportType): bool {.impl: "glassblock_canProvideSupport".} =
  true

proc buildDescriptionName(self: GlassBlock, aux: uint8): string {.impl: "glassblock_buildDescriptionName".} =
  if self.blockId.value == Block.mStainedGlass.blockId.value:
    return Block.mGlass.buildDescriptionName(aux)
  Block_buildDescriptionName(self, aux)

proc asItemInstance(self: GlassBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "glassblock_asItemInstance".} =
  if self.blockId.value == Block.mStainedGlass.blockId.value:
    return initItemInstance(Block.mGlass)
  Block_asItemInstance(self, region, pos, aux)

proc getSilkTouchItemInstance(self: GlassBlock, aux: uint8): ItemInstance {.impl: "glassblock_getSilkTouchItemInstance".} =
  if self.blockId.value == Block.mStainedGlass.blockId.value:
    return initItemInstance(Block.mGlass)
  Block_getSilkTouchItemInstance(self, aux)

proc destruct(self: GlassBlock) {.impl: "glassblock_destruct".} =
  Block_destruct(self)
