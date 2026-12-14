import api

proc destruct(self: WaterLilyBlockItem) {.impl: "waterlilyblockitem_destruct".} = Item_destruct(self)

proc isLiquidClipItem(self: WaterLilyBlockItem, aux: int32): bool {.impl: "waterlilyblockitem_isLiquidClipItem".} = true

proc useOn(self: WaterLilyBlockItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "waterlilyblockitem_useOn".} =
  let region = entity.getRegion()
  if not region.getMaterial(pos).isType(MaterialType(5)):
    if not region.getMaterial(pos).isType(MaterialType(0x12)):
      return false
  let fb = entity.getRegion().getBlockAndData(pos)
  let blk = Block.mBlocks[fb.id.value]
  let above = BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)
  if blk == nil:
    return false
  if not region.isEmptyBlock(above.x, above.y, above.z):
    return false
  if not (blk.getMaterial().isType(MaterialType(5)) and fb.data == 0):
    if not blk.getMaterial().isType(MaterialType(0x12)):
      return false
  discard region.setBlockAndData(above, FullBlock(id: Block.mWaterlily.blockId, data: 0), 3, entity)
  entity.useItem(inst)
  true
