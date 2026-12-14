import api, itemutil

proc getDestroySpeed(self: DiggerItem, inst: ItemInstance, blk: Block): float32 {.impl: "diggeritem_getDestroySpeed".} =
  if not self.blockSet[blk.blockId.value]:
    return 1.0'f32
  self.speed + self.destroySpeedBonus(inst)

proc getAttackDamage(self: DiggerItem): int32 {.impl: "diggeritem_getAttackDamage".} = self.attackDamage

proc isHandEquipped(self: DiggerItem): bool {.impl: "diggeritem_isHandEquipped".} = true

proc appendFormattedHovertext(self: DiggerItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "diggeritem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, showCategory)
  let sharpness = EnchantUtils.getEnchantLevel(9, inst)
  let line = "+" & Util.toString(float32(self.attackDamage) + float32(sharpness) * 1.25'f32) & " " &
    I18n.get("attribute.name.generic.attackDamage")
  text.add("\n\n" & formatBlue & line & formatReset)

proc isValidRepairItem(self: DiggerItem, source: ItemInstance, repair: ItemInstance): bool {.impl: "diggeritem_isValidRepairItem".} =
  let t = self.tier[].getTierItem()
  if (repair.item != nil) == (t.item != nil):
    if t.item != nil:
      if t.item == repair.item:
        return true
    if t.blockObj != nil and repair.blockObj != nil and t.blockObj == repair.blockObj:
      return true
  false

proc getEnchantValue(self: DiggerItem): int32 {.impl: "diggeritem_getEnchantValue".} = self.tier.enchantmentValue

proc mineBlock(self: DiggerItem, inst: var ItemInstance, blockId: BlockID, x: int32, y: int32, z: int32, owner: Entity): bool {.impl: "diggeritem_mineBlock".} =
  let blk = Block.mBlocks[blockId.value]
  if blk != nil and blk.canHurtAndBreakItem():
    inst.hurtAndBreak(1, owner)
  true

proc destruct(self: DiggerItem) {.impl: "diggeritem_destruct".} =
  self.blocks = @[]
  Item_destruct(self)
