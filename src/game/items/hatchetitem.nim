import api

proc construct(self: HatchetItem, name: string, id: int32, tier: var ItemTier) {.impl: "hatchetitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.speed = tier.speed
  self.tier = addr tier
  self.maxStackSize = 1
  discard Item_setMaxDamage(self, tier.uses)
  self.attackDamage = tier.damage + 3

  let blocks = @[unowned(Block.mWoodPlanks), unowned(Block.mBookshelf), unowned(Block.mLog), unowned(Block.mLog2), unowned(Block.mChest), unowned(Block.mDoubleWoodenSlab), unowned(Block.mWoodenSlab), unowned(Block.mPumpkin), unowned(Block.mLitPumpkin), unowned(Block.mMelon), unowned(Block.mLadder), unowned(Block.mWoodButton), unowned(Block.mWoodPressurePlate)]
  for b in blocks:
    self.blockSet[b.blockId.value] = true

proc getDestroySpeed(self: HatchetItem, inst: ItemInstance, blk: Block): float32 {.impl: "hatchetitem_getDestroySpeed".} =
  let mat = blk.getMaterial()
  if mat.isType(MaterialType(2)) or mat.isType(MaterialType(8)) or mat.isType(MaterialType(9)):
    return self.speed + self.destroySpeedBonus(inst)
  if not self.blockSet[blk.blockId.value]:
    return 1.0'f32
  self.speed + self.destroySpeedBonus(inst)

proc getEnchantSlot(self: HatchetItem): int32 {.impl: "hatchetitem_getEnchantSlot".} = 0x200

proc destruct(self: HatchetItem) {.impl: "hatchetitem_destruct".} = DiggerItem_destruct(self)
