import api

proc destruct(self: StoneSlabBlockItem) {.impl: "stoneslabblockitem_destruct".} = Item_destruct(self)

proc getLevelDataForAuxValue(self: StoneSlabBlockItem, aux: int32): int32 {.impl: "stoneslabblockitem_getLevelDataForAuxValue".} = aux

proc calculatePlacePos(self: StoneSlabBlockItem, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "stoneslabblockitem_calculatePlacePos".} = true

proc useOn(self: StoneSlabBlockItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "stoneslabblockitem_useOn".} =
  var placeFace = face
  if inst.count == 0:
    return false
  let region = entity.getRegion()
  let level = region.getLevel2()
  let fb = region.getBlockAndData(pos)
  let st = Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x18))
  let kind = (uint32(fb.data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))
  let bottom = SlabBlock.isBottomSlab(int32(fb.data))
  var otherBlock = false
  if fb.id.value != Block.mStoneSlab.blockId.value:
    otherBlock = fb.id.value != Block.mStoneSlab2.blockId.value
  var mismatch = true
  if int32(kind and 0xff) == int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))):
    mismatch = int32(fb.id.value) != inst.getId()
  if not (face == 1 and bottom):
    otherBlock = otherBlock or (bottom or face != 0)
  if mismatch or otherBlock:
    if self.tryToConvertTargetBlock(region, level, pos.neighbor(face), inst, entity):
      return true
    var target = pos
    discard BlockItem_calculatePlacePos(self, inst, entity, placeFace, target)
    return BlockItem_useOn(self, inst, entity, target, placeFace, clickX, clickY, clickZ)
  var buf = initAABB()
  let full = if fb.id.value == Block.mStoneSlab.blockId.value: Block.mDoubleStoneSlab.blockId else: Block.mDoubleStoneSlab2.blockId
  let box = Block.mBlocks[full.value].getAABB(region, pos, buf, 0, false, 0)
  if region.isUnobstructedByEntities(box, nil) and region.setBlockAndData(pos, full, uint8(kind and 0xff), 3, entity):
    let at = Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32)
    level.broadcastSoundEvent(region, LevelSoundEvent(0), at, int32(full.value), EntityType(1), false, false)
    entity.useItem(inst)
  true

proc tryToConvertTargetBlock(self: StoneSlabBlockItem, region: BlockSource, level: Level, pos: BlockPos, inst: var ItemInstance, entity: Entity): bool {.impl: "stoneslabblockitem_tryToConvertTargetBlock".} =
  let fb = region.getBlockAndData(pos)
  if fb.id.value != Block.mStoneSlab.blockId.value and fb.id.value != Block.mStoneSlab2.blockId.value:
    return false
  let st = Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x18))
  let kind = (uint32(fb.data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))
  if int32(kind) != int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))):
    return false
  var buf = initAABB()
  let full = if fb.id.value == Block.mStoneSlab.blockId.value: Block.mDoubleStoneSlab.blockId else: Block.mDoubleStoneSlab2.blockId
  let box = Block.mBlocks[full.value].getAABB(region, pos, buf, 0, false, 0)
  if region.isUnobstructedByEntities(box, nil):
    if region.setBlockAndData(pos, full, uint8(kind and 0xff), 3, entity):
      let at = Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32)
      level.broadcastSoundEvent(region, LevelSoundEvent(0), at, int32(full.value), EntityType(1), false, false)
      entity.useItem(inst)
  true
