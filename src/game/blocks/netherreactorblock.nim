import api

proc construct(self: NetherReactorBlock, name: string, id: int32, a2: Material) {.impl: "netherreactorblock_construct".} =
  construct(EntityBlock(self), name, id, a2)
  self.blockEntityType = BlockEntityType(3)

proc spawnResources(self: NetherReactorBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: float32, a4: int32) {.impl: "netherreactorblock_spawnResources".} =
  if not a0.getLevel2().isClientSide():
    for i in 0 ..< 6:
      discard self.popResource(a0, a1, initItemInstance(Item.mIronIngot, 1))
    for i in 0 ..< 3:
      discard self.popResource(a0, a1, initItemInstance(Item.mDiamond, 1))

proc destruct(self: NetherReactorBlock) {.impl: "netherreactorblock_destruct".} =
  Block_destruct(self)
