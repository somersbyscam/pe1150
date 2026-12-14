import api

proc construct(self: ShovelItem, name: string, id: int32, tier: var ItemTier) {.impl: "shovelitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.speed = tier.speed
  self.tier = addr tier
  self.maxStackSize = 1
  discard Item_setMaxDamage(self, tier.uses)
  self.attackDamage = tier.damage + 1

  let blocks = @[unowned(Block.mGrass), unowned(Block.mDirt), unowned(Block.mSand), unowned(Block.mConcretePowder), unowned(Block.mGravel), unowned(Block.mTopSnow), unowned(Block.mSnow), unowned(Block.mClay), unowned(Block.mFarmland), unowned(Block.mMycelium), unowned(Block.mPodzol), unowned(Block.mSoulSand), unowned(Block.mGrassPathBlock)]
  for b in blocks:
    self.blockSet[b.blockId.value] = true

proc canDestroySpecial(self: ShovelItem, blk: Block): bool {.impl: "shovelitem_canDestroySpecial".} =
  if blk.hasProperty(BlockProperty(0x2000)):
    return true
  blk.hasProperty(BlockProperty(8))

proc useOn(self: ShovelItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "shovelitem_useOn".} =
  let region = entity.getRegion()
  let above = region.getBlockID(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z))
  let level = region.getLevel2()
  if face == 0:
    return false
  if above.value != 0:
    return false
  let soundPos = Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32)
  let ground = region.getBlockID(pos)
  if ground.value == Block.mGrass.blockId.value:
    let path = Block.mGrassPathBlock
    level.broadcastSoundEvent(region, LevelSoundEvent(0), soundPos, int32(path.blockId.value), EntityType(1), false, false)
    inst.hurtAndBreak(1, entity)
    if level.isClientSide():
      return true
    discard region.setBlockAndData(pos, FullBlock(id: path.blockId, data: 0), 3, entity)
    return true
  let snow = Block.mSnow
  if ground.value == snow.blockId.value:
    level.broadcastSoundEvent(region, LevelSoundEvent(0), soundPos, int32(ground.value), EntityType(1), false, false)
    inst.hurtAndBreak(1, entity)
    if level.isClientSide():
      return true
    snow.spawnResources(region, pos, int32(region.getData(pos)), 1.0'f32, 0)
    discard region.setBlockAndData(pos, FullBlock(id: BlockID.AIR, data: 0), 3, entity)
    return true
  let topSnow = TopSnowBlock(Block.mTopSnow)
  if ground.value != topSnow.blockId.value:
    return false
  level.broadcastSoundEvent(region, LevelSoundEvent(0), soundPos, int32(ground.value), EntityType(1), false, false)
  inst.hurtAndBreak(1, entity)
  if level.isClientSide():
    return true
  let data = region.getData(pos)
  topSnow.spawnResources(region, pos, int32(data), 1.0'f32, 0)
  discard region.setBlockAndData(pos, TopSnowBlock.dataIDToRecoverableFullBlock(region, pos, data), 3, entity)
  true

proc getEnchantSlot(self: ShovelItem): int32 {.impl: "shovelitem_getEnchantSlot".} = 0x800

proc destruct(self: ShovelItem) {.impl: "shovelitem_destruct".} = DiggerItem_destruct(self)
