import api

proc construct(self: WoodButtonBlock, name: string, id: int32) {.impl: "woodbuttonblock_construct".} =
  construct(ButtonBlock(self), name, id, true)

proc asItemInstance(self: WoodButtonBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "woodbuttonblock_asItemInstance".} =
  initItemInstance(Block.mWoodButton, 1, 5)

proc destruct(self: WoodButtonBlock) {.impl: "woodbuttonblock_destruct".} =
  Block_destruct(self)
