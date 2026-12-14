import api

proc destruct(self: TopSnowBlockItem) {.impl: "topsnowblockitem_destruct".} = Item_destruct(self)

proc getLevelDataForAuxValue(self: TopSnowBlockItem, aux: int32): int32 {.impl: "topsnowblockitem_getLevelDataForAuxValue".} = aux

proc useOn(self: TopSnowBlockItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "topsnowblockitem_useOn".} =
  if inst.count == 0:
    return false
  let region = entity.getRegion()
  let level = region.getLevel2()
  var target = pos
  var fb = region.getBlockAndData(target)
  var isSnow = fb.id.value == Block.mTopSnow.blockId.value
  var faceUp = cast[uint8](face) == 1
  var recoverable = false
  if not isSnow:
    recoverable = TopSnowBlock.checkIsRecoverableBlock(fb.id)
    if not faceUp and not recoverable:
      target = target.neighbor(face)
      fb = region.getBlockAndData(target)
      isSnow = fb.id.value == Block.mTopSnow.blockId.value
      faceUp = false
      if not isSnow:
        recoverable = TopSnowBlock.checkIsRecoverableBlock(fb.id)
  var placeFace = face
  if isSnow:
    if TopSnowBlock.dataIDToHeight(region.getBlockAndData(target).data) < TopSnowBlock.MAX_HEIGHT:
      let box = initAABB(float32(target.x), float32(target.y), float32(target.z), float32(target.x) + 1.0'f32,
        float32(target.y) + 1.0'f32, 1.0'f32 + float32(target.z))
      if not region.isUnobstructedByEntities(box, nil):
        return false
      let id = Block.mTopSnow.blockId
      let data = TopSnowBlock.buildData(region, target, 1, true)
      discard region.setBlockAndData(target, FullBlock(id: id, data: uint8(data)), 3, entity)
      let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
      let soundPos = initVec3(BlockPos(x: half.x +% target.x, y: half.y +% target.y, z: half.z +% target.z))
      level.broadcastSoundEvent(region, LevelSoundEvent(5), soundPos, int32(Block.mTopSnow.blockId.value), EntityType(1), false, false)
      entity.useItem(inst)

      let left = inst.count - 1'u8
      let most = inst.getMaxStackSize()
      inst.count = if most < left: most else: left
      return true
    if not faceUp:
      return false
    target.y = target.y +% 1
  elif recoverable:
    placeFace = 1
  if not region.mayPlace(Block.mTopSnow.blockId, target, placeFace, entity, false, nil):
    return false
  let aux = self.getLevelDataForAuxValue(int32(cast[int16](uint16(inst.getAuxValue() and 0xffff))))
  let data = Block.mTopSnow.getPlacementDataValue(entity, target, placeFace, Vec3(x: clickX, y: clickY, z: clickZ), aux)
  if region.setBlockAndData(target, FullBlock(id: self.blockId, data: uint8(data and 0xff)), 3, entity):
    let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
    let soundPos = initVec3(BlockPos(x: half.x +% target.x, y: half.y +% target.y, z: half.z +% target.z))
    level.broadcastSoundEvent(region, LevelSoundEvent(0), soundPos, int32(Block.mTopSnow.blockId.value), EntityType(1), false, false)
    entity.useItem(inst)
  true
