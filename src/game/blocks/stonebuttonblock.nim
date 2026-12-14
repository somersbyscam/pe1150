import api

proc construct(self: StoneButtonBlock, name: string, id: int32) {.impl: "stonebuttonblock_construct".} =
  construct(ButtonBlock(self), name, id, false)

proc asItemInstance(self: StoneButtonBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "stonebuttonblock_asItemInstance".} =
  initItemInstance(Block.mStoneButton, 1, 5)

proc destruct(self: StoneButtonBlock) {.impl: "stonebuttonblock_destruct".} =
  Block_destruct(self)
