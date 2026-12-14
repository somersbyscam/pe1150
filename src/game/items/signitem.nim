import api

proc destruct(self: SignItem) {.impl: "signitem_destruct".} = Item_destruct(self)

proc calculatePlacePos(self: SignItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "signitem_calculatePlacePos".} =
  if face == 0:
    return false
  let region = entity.getRegion()
  if not region.getMaterial(pos).isSolid():
    return false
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
  true

proc useOn(self: SignItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "signitem_useOn".} =
  let region = entity.getRegion()
  if not Block.mSign.mayPlace(region, pos):
    return false
  var fb: FullBlock
  if face == 1:
    let rot = entity.getRotation()
    let f = (rot.y + 180.0'f32) * 0.04444444552063942'f32 + 0.5'f32
    let i = ftoi(f)
    let dir = (i -% int32(float32(i) > f)) and 0xf
    let st = Block.mSign.getBlockState(BlockStateBlockStates(0xf))
    fb = FullBlock(id: Block.mSign.blockId, data: uint8((cast[uint32](dir) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff))
  else:
    let st = Block.mSign.getBlockState(BlockStateBlockStates(0xf))
    fb = FullBlock(id: Block.mWallSign.blockId, data: uint8((cast[uint32](int32(face)) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff))
  discard region.setBlockAndData(pos, fb, 3, entity)
  if entity.hasCategory(EntityCategory(1)):
    MinecraftEventing.fireEventItemUsed(Player(entity), inst, MinecraftEventingUseMethod(6))
  entity.useItem(inst)
  if region.getBlockEntity(pos) != nil:
    if entity.hasCategory(EntityCategory(1)):
      var target = pos
      if not self.updateCustomBlockEntityTag(region, inst, target):
        Player(entity).openSign(pos)
  true
