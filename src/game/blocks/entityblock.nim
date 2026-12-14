import api

proc triggerEvent(self: EntityBlock, region: BlockSource, pos: BlockPos, b0: int32, b1: int32) {.impl: "entityblock_triggerEvent".} =
  Block_triggerEvent(self, region, pos, b0, b1)
  let be = region.getBlockEntity(pos.x, pos.y, pos.z)
  if be != nil:
    be.triggerEvent(b0, b1)

proc construct(self: EntityBlock, name: string, id: int32, material: Material) {.impl: "entityblock_construct".} =
  construct(Block(self), name, id, material)

proc newBlockEntity(self: EntityBlock, pos: BlockPos, id: BlockID): BlockEntity {.impl: "entityblock_newBlockEntity".} =
  BlockEntityFactory.createBlockEntity(self.getBlockEntityType(), pos, id)

proc neighborChanged(self: EntityBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "entityblock_neighborChanged".} =
  let be = region.getBlockEntity(pos)
  if be != nil:
    be.onNeighborChanged(region, neighborPos)

proc destruct(self: EntityBlock) {.impl: "entityblock_destruct".} =
  Block_destruct(self)
