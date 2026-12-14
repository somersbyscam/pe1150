import api

proc construct(self: PickaxeItem, name: string, id: int32, tier: var ItemTier) {.impl: "pickaxeitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.speed = tier.speed
  self.tier = addr tier
  self.maxStackSize = 1
  discard Item_setMaxDamage(self, tier.uses)
  self.attackDamage = tier.damage + 2

  let blocks = @[unowned(Block.mCobblestone), unowned(Block.mDoubleStoneSlab), unowned(Block.mStoneSlab), unowned(Block.mStone), unowned(Block.mConcrete), unowned(Block.mSandStone), unowned(Block.mMossyCobblestone), unowned(Block.mIronOre), unowned(Block.mIronBlock), unowned(Block.mCoalOre), unowned(Block.mGoldBlock), unowned(Block.mGoldOre), unowned(Block.mDiamondOre), unowned(Block.mDiamondBlock), unowned(Block.mIce), unowned(Block.mLapisOre), unowned(Block.mLapisBlock), unowned(Block.mRedStoneOre), unowned(Block.mLitRedStoneOre), unowned(Block.mRail), unowned(Block.mDetectorRail), unowned(Block.mGoldenRail), unowned(Block.mActivatorRail)]
  for b in blocks:
    self.blockSet[b.blockId.value] = true

proc canDestroySpecial(self: PickaxeItem, blk: Block): bool {.impl: "pickaxeitem_canDestroySpecial".} =
  if Block.mObsidian == blk or Block.mGlowingObsidian == blk:
    return self.tier.level == 3
  if not (Block.mDiamondBlock == blk or Block.mDiamondOre == blk or
      Block.mEmeraldBlock == blk or Block.mEmeraldOre == blk or
      Block.mGoldBlock == blk or Block.mGoldOre == blk):
    if Block.mIronBlock == blk or Block.mIronOre == blk or
        Block.mLapisBlock == blk or Block.mLapisOre == blk:
      return 0 < self.tier.level
    if Block.mRedStoneOre != blk and Block.mLitRedStoneOre != blk:
      let mat = blk.getMaterial()
      if mat.isType(MaterialType(3)):
        return true
      return mat.isType(MaterialType(4))
  1 < self.tier.level

proc getDestroySpeed(self: PickaxeItem, inst: ItemInstance, blk: Block): float32 {.impl: "pickaxeitem_getDestroySpeed".} =
  let mat = blk.getMaterial()
  if mat.isType(MaterialType(4)) or mat.isType(MaterialType(3)):
    return self.speed + self.destroySpeedBonus(inst)
  if not self.blockSet[blk.blockId.value]:
    return 1.0'f32
  self.speed + self.destroySpeedBonus(inst)

proc getEnchantSlot(self: PickaxeItem): int32 {.impl: "pickaxeitem_getEnchantSlot".} = 0x400

proc destruct(self: PickaxeItem) {.impl: "pickaxeitem_destruct".} = DiggerItem_destruct(self)
