import api
import game/blocks/blockstypes

proc construct(self: ActivatorRailBlock, name: string, id: int32) {.impl: "activatorrailblock_construct".} =
  construct(BaseRailBlock(self), name, id, true)
  Block_setTicking(self, false)

proc getVariant(self: ActivatorRailBlock, aux: int32): int32 {.impl: "activatorrailblock_getVariant".} =
  int32(blockStateValue(Block.mActivatorRail.getBlockState(BlockStateBlockStates(0x1f)), uint8(aux and 0xff)))

proc onRedstoneUpdate(self: ActivatorRailBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "activatorrailblock_onRedstoneUpdate".} =
  if not region.getLevel2().isClientSide():
    let cur = region.getBlockAndData(pos)
    let st = Block.mActivatorRail.getBlockState(BlockStateBlockStates(0x1f))
    var data = blockStateInsert(st, cur.data, uint32(blockStateValue(st, cur.data) == 0))
    if 0 < strength:
      data = blockStateInsert(st, data, 1)
    discard region.setBlockAndData(pos, FullBlock(id: cur.id, data: data), 2, nil)

proc destruct(self: ActivatorRailBlock) {.impl: "activatorrailblock_destruct".} =
  Block_destruct(self)
