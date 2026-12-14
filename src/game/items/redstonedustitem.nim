import api

proc useOn(self: RedStoneDustItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "redstonedustitem_useOn".} =
  let region = entity.getRegion()
  let dust = Block.mRedStoneDust
  let ok = dust.mayPlace(region, pos)
  if ok:
    entity.useItem(inst)
    discard region.removeBlock(pos)
    discard region.setBlock(pos, dust.blockId, 2)
  ok

proc calculatePlacePos(self: RedStoneDustItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "redstonedustitem_calculatePlacePos".} =
  let region = entity.getRegion()
  if not region.getBlock(pos).canBeBuiltOver(region, pos):
    if face == 0:
      pos.y = pos.y -% 1
    if face == 1:
      pos.y = pos.y +% 1
    if face == 2:
      pos.z = pos.z -% 1
    if face == 3:
      pos.z = pos.z +% 1
    if face == 4:
      pos.x = pos.x -% 1
    if face == 5:
      pos.x = pos.x +% 1
    if not region.isEmptyBlock(pos):
      return false
  true

proc destruct(self: RedStoneDustItem) {.impl: "redstonedustitem_destruct".} = Item_destruct(self)
