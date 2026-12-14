import api

proc construct(self: HoeItem, name: string, id: int32, tier: ItemTier) {.impl: "hoeitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.tier = tier
  discard Item_setMaxDamage(self, tier.uses)
  self.maxStackSize = 1

proc useOn(self: HoeItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "hoeitem_useOn".} =
  let region = entity.getRegion()
  let level = region.getLevel2()
  let ground = region.getBlockID(pos)
  let above = region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  if face != 0 and above.value == 0:
    if ground.value == Block.mGrass.blockId.value or ground.value == Block.mDirt.blockId.value or
        ground.value == Block.mGrassPathBlock.blockId.value:
      let farmland = Block.mFarmland
      level.broadcastSoundEvent(region, LevelSoundEvent(0), Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32), int32(farmland.blockId.value), EntityType(1), false, false)
      inst.hurtAndBreak(1, entity)
      if not level.isClientSide():
        discard region.setBlockAndData(pos, FullBlock(id: farmland.blockId, data: 0), 3, entity)
      return true
    return false
  false

proc isHandEquipped(self: HoeItem): bool {.impl: "hoeitem_isHandEquipped".} = true

proc getEnchantSlot(self: HoeItem): int32 {.impl: "hoeitem_getEnchantSlot".} = 0x40

proc destruct(self: HoeItem) {.impl: "hoeitem_destruct".} = Item_destruct(self)
