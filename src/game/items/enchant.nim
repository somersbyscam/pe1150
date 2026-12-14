import api

proc construct(self: Enchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "enchant_construct".} =
  self.enchantType = enchantType
  self.frequency = frequency
  self.primarySlots = primarySlots
  self.secondarySlots = secondarySlots
  self.compatibility = EnchantUtils.determineCompatibility(enchantType)
  self.description = description
  self.stringId = stringId

proc destruct(self: Enchant) {.impl: "enchant_destruct".} = discard

proc getFrequency(self: Enchant): int32 {.impl: "enchant_getFrequency".} = self.frequency

proc getMinLevel(self: Enchant): int32 {.impl: "enchant_getMinLevel".} = 1

proc getMaxLevel(self: Enchant): int32 {.impl: "enchant_getMaxLevel".} = 1

proc getMinCost(self: Enchant, level: int32): int32 {.impl: "enchant_getMinCost".} = (level * 10) or 1

proc getMaxCost(self: Enchant, level: int32): int32 {.impl: "enchant_getMaxCost".} = self.getMinCost(level) + 5

proc getDamageProtection(self: Enchant, level: int32, source: EntityDamageSource): int32 {.impl: "enchant_getDamageProtection".} = 0

proc getDamageBonus(self: Enchant, level: int32, target: Entity): float32 {.impl: "enchant_getDamageBonus".} = 0.0

proc doPostAttack(self: Enchant, attacker: Mob, target: Mob, level: int32) {.impl: "enchant_doPostAttack".} = discard

proc doPostHurt(self: Enchant, inst: var ItemInstance, victim: Mob, attacker: Mob, level: int32) {.impl: "enchant_doPostHurt".} = discard

proc isMeleeDamageEnchant(self: Enchant): bool {.impl: "enchant_isMeleeDamageEnchant".} = false

proc isProtectionEnchant(self: Enchant): bool {.impl: "enchant_isProtectionEnchant".} = false

proc isTreasureOnly(self: Enchant): bool {.impl: "enchant_isTreasureOnly".} = false

proc isCompatibleWith(self: Enchant, otherType: int32): bool {.impl: "enchant_isCompatibleWith".} =
  if self.compatibility != 0:
    return self.compatibility != Enchant.mEnchants[otherType].compatibility
  true

proc canEnchant(self: Enchant, inst: ItemInstance): bool {.impl: "enchant_canEnchant".} =
  if inst.item == nil:
    return false
  let slot = inst.item.getEnchantSlot()
  if slot == 0:
    return false
  if (self.primarySlots and slot) != 0:
    return true
  (self.secondarySlots and slot) != 0

proc canEnchant(self: Enchant, slot: int32): bool {.impl: "enchant_canEnchantV2".} =
  if slot == 0:
    return false
  if (self.primarySlots and slot) != 0:
    return true
  (self.secondarySlots and slot) != 0

proc canPrimaryEnchant(self: Enchant, inst: ItemInstance): bool {.impl: "enchant_canPrimaryEnchant".} =
  if inst.item == nil:
    return false
  (self.primarySlots and inst.item.getEnchantSlot()) != 0

proc canPrimaryEnchant(self: Enchant, slot: int32): bool {.impl: "enchant_canPrimaryEnchantV2".} = (slot and self.primarySlots) != 0

proc canSecondaryEnchant(self: Enchant, inst: ItemInstance): bool {.impl: "enchant_canSecondaryEnchant".} =
  if inst.item == nil:
    return false
  (self.secondarySlots and inst.item.getEnchantSlot()) != 0

proc canSecondaryEnchant(self: Enchant, slot: int32): bool {.impl: "enchant_canSecondaryEnchantV2".} = (slot and self.secondarySlots) != 0

proc getDescription(self: Enchant): string {.impl: "enchant_getDescription".} =
  I18n.get(self.description)

proc getStringId(self: Enchant): string {.impl: "enchant_getStringId".} = self.stringId

proc initEnchants(T: typedesc[Enchant]) {.impl: "enchant_initEnchants".} =
  if Enchant.mEnchants.len == 0:
    Enchant.mEnchants.setLen(0x1b)
    Enchant.mEnchants[0] = newProtectionEnchant(0, 10, "protection", "enchantment.protect.all", 0xf, 0)
    Enchant.mEnchants[1] = newProtectionEnchant(1, 5, "fire_protection", "enchantment.protect.fire", 0xf, 0)
    Enchant.mEnchants[2] = newProtectionEnchant(2, 5, "feather_falling", "enchantment.protect.fall", 4, 0)
    Enchant.mEnchants[3] = newProtectionEnchant(3, 2, "blast_protection", "enchantment.protect.explosion", 0xf, 0)
    Enchant.mEnchants[4] = newProtectionEnchant(4, 5, "projectile_protection", "enchantment.protect.projectile", 0xf, 0)
    Enchant.mEnchants[5] = newProtectionEnchant(5, 1, "thorns", "enchantment.thorns", 2, 0xd)
    Enchant.mEnchants[8] = newSwimEnchant(8, 2, "aqua_affinity", "enchantment.waterWorker", 1, 0)
    Enchant.mEnchants[6] = newSwimEnchant(6, 2, "respiration", "enchantment.oxygen", 1, 0)
    Enchant.mEnchants[7] = newSwimEnchant(7, 2, "depth_strider", "enchantment.waterWalker", 4, 0)
    Enchant.mEnchants[9] = newMeleeWeaponEnchant(9, 10, "sharpness", "enchantment.damage.all", 0x10, 0x200)
    Enchant.mEnchants[10] = newMeleeWeaponEnchant(10, 5, "smite", "enchantment.damage.undead", 0x10, 0x200)
    Enchant.mEnchants[11] = newMeleeWeaponEnchant(11, 5, "bane_of_arthropods", "enchantment.damage.arthropods", 0x10, 0x200)
    Enchant.mEnchants[12] = newMeleeWeaponEnchant(12, 5, "knockback", "enchantment.knockback", 0x10, 0)
    Enchant.mEnchants[13] = newMeleeWeaponEnchant(13, 2, "fire_aspect", "enchantment.fire", 0x10, 0)
    Enchant.mEnchants[23] = newLootEnchant(23, 2, "luck_of_the_sea", "enchantment.lootBonusFishing", 0x1000, 0)
    Enchant.mEnchants[18] = newLootEnchant(18, 2, "fortune", "enchantment.lootBonusDigger", 0xe00, 0)
    Enchant.mEnchants[14] = newLootEnchant(14, 2, "looting", "enchantment.lootBonus", 0x10, 0)
    Enchant.mEnchants[15] = newDiggingEnchant(15, 10, "efficiency", "enchantment.digging", 0xe00, 0x80)
    Enchant.mEnchants[17] = newDiggingEnchant(17, 5, "unbreaking", "enchantment.durability", 0x1e3f, 0x61c0)
    Enchant.mEnchants[16] = newDiggingEnchant(16, 1, "silk_touch", "enchantment.untouching", 0xe00, 0x80)
    Enchant.mEnchants[19] = newBowEnchant(19, 10, "power", "enchantment.arrowDamage", 0x20, 0)
    Enchant.mEnchants[20] = newBowEnchant(20, 2, "punch", "enchantment.arrowKnockback", 0x20, 0)
    Enchant.mEnchants[21] = newBowEnchant(21, 2, "flame", "enchantment.arrowFire", 0x20, 0)
    Enchant.mEnchants[22] = newBowEnchant(22, 1, "infinity", "enchantment.arrowInfinite", 0x20, 0)
    Enchant.mEnchants[24] = newFishingEnchant(24, 2, "lure", "enchantment.fishingSpeed", 0x1000, 0)
    Enchant.mEnchants[25] = newFrostWalkerEnchant(25, 2, "frost_walker", "enchantment.frostwalker", 4, 0)
    Enchant.mEnchants[26] = newMendingEnchant(26, 2, "mending", "enchantment.mending", 0x1e3f, 0x61c0)

proc teardownEnchants(T: typedesc[Enchant]) {.impl: "enchant_teardownEnchants".} =
  for i in 0 ..< Enchant.mEnchants.len:
    Enchant.mEnchants[i] = nil
  Enchant.mEnchants.setLen(0)
