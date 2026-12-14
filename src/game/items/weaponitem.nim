import api, itemutil

proc destruct(self: WeaponItem) {.impl: "weaponitem_destruct".} = Item_destruct(self)

proc canDestroySpecial(self: WeaponItem, blk: Block): bool {.impl: "weaponitem_canDestroySpecial".} =
  blk.blockId.value == Block.mWeb.blockId.value

proc getAttackDamage(self: WeaponItem): int32 {.impl: "weaponitem_getAttackDamage".} = self.damage

proc isHandEquipped(self: WeaponItem): bool {.impl: "weaponitem_isHandEquipped".} = true

proc canDestroyInCreative(self: WeaponItem): bool {.impl: "weaponitem_canDestroyInCreative".} = false

proc appendFormattedHovertext(self: WeaponItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "weaponitem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, false)
  let sharpness = EnchantUtils.getEnchantLevel(9, inst)
  let line = "+" & Util.toString(float32(self.damage) + float32(sharpness) * 1.25'f32) & " " &
    I18n.get("attribute.name.generic.attackDamage")
  text.add("\n\n" & formatBlue & line & formatReset)

proc isValidRepairItem(self: WeaponItem, source: ItemInstance, repair: ItemInstance): bool {.impl: "weaponitem_isValidRepairItem".} =
  let t = self.tier[].getTierItem()
  if (repair.item != nil) == (t.item != nil):
    if t.item != nil:
      if t.item == repair.item:
        return true
    if t.blockObj != nil and repair.blockObj != nil and t.blockObj == repair.blockObj:
      return true
  false

proc getEnchantSlot(self: WeaponItem): int32 {.impl: "weaponitem_getEnchantSlot".} = 0x10

proc getEnchantValue(self: WeaponItem): int32 {.impl: "weaponitem_getEnchantValue".} = self.tier.enchantmentValue

proc use(self: WeaponItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "weaponitem_use".} = addr inst

proc getDestroySpeed(self: WeaponItem, inst: ItemInstance, blk: Block): float32 {.impl: "weaponitem_getDestroySpeed".} =
  if blk.blockId.value == Block.mWeb.blockId.value:
    return 15.0'f32
  1.5'f32

proc hurtEnemy(self: WeaponItem, inst: var ItemInstance, target: Mob, attacker: Mob) {.impl: "weaponitem_hurtEnemy".} =
  inst.hurtAndBreak(1, attacker)
