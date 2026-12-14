import api

proc destruct(self: ShearsItem) {.impl: "shearsitem_destruct".} = Item_destruct(self)

proc canDestroySpecial(self: ShearsItem, blk: Block): bool {.impl: "shearsitem_canDestroySpecial".} =
  blk == Block.mWeb

proc getEnchantSlot(self: ShearsItem): int32 {.impl: "shearsitem_getEnchantSlot".} = 0x80

proc getDestroySpeed(self: ShearsItem, inst: ItemInstance, blk: Block): float32 {.impl: "shearsitem_getDestroySpeed".} =
  var f = 1.0'f32
  if inst.valid and inst.item != nil and not inst.isNull():
    let lvl = EnchantUtils.getEnchantLevel(15, inst)
    f = 0.0'f32
    if 0 < lvl:
      f = float32(lvl) * float32(lvl) + 1.0'f32
  if blk.blockId.value == Block.mWeb.blockId.value or blk.hasProperty(BlockProperty(0x20)):
    f = f + 15.0'f32
  elif blk.blockId.value == Block.mWool.blockId.value:
    f = f + 5.0'f32
  else:
    f = 1.0'f32
  f

proc mineBlock(self: ShearsItem, inst: var ItemInstance, blockId: BlockID, x: int32, y: int32, z: int32, owner: Entity): bool {.impl: "shearsitem_mineBlock".} =
  var amount = 1'i32
  let id = blockId.value
  if not (not blockId.hasProperty(BlockProperty(0x20)) and id != Block.mWeb.blockId.value and
      id != Block.mTallgrass.blockId.value and id != Block.mDoublePlant.blockId.value and
      id != Block.mVine.blockId.value):
    inst.hurtAndBreak(amount, owner)
    return true
  let blk = Block.mBlocks[id]
  if blk == nil:
    return true
  if not blk.canHurtAndBreakItem():
    return true
  inst.hurtAndBreak(2, owner)
  true
