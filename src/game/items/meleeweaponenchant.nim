import api

proc construct(self: MeleeWeaponEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "meleeweaponenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: MeleeWeaponEnchant, level: int32): int32 {.impl: "meleeweaponenchant_getMinCost".} =
  const base = [1'i32, 5, 5, 5, 10]
  const perLevel = [11'i32, 8, 8, 20, 20]
  var b = -1'i32
  var p = -1'i32
  if uint32(self.enchantType - 9) < 5'u32:
    b = base[self.enchantType - 9]
    p = perLevel[self.enchantType - 9]
  (level - 1) * p + b

proc getMaxCost(self: MeleeWeaponEnchant, level: int32): int32 {.impl: "meleeweaponenchant_getMaxCost".} =
  if (self.enchantType and (not 1'i32)) == 0xc:
    return Enchant_getMinCost(self, level) + 0x32
  self.getMinCost(level) + 0x14

proc getMaxLevel(self: MeleeWeaponEnchant): int32 {.impl: "meleeweaponenchant_getMaxLevel".} =
  const maxLevel = [5'i32, 5, 5, 2, 2]
  if uint32(self.enchantType - 9) < 5'u32:
    return maxLevel[self.enchantType - 9]
  -1

proc getDamageBonus(self: MeleeWeaponEnchant, level: int32, target: Entity): float32 {.impl: "meleeweaponenchant_getDamageBonus".} =
  var bonus = 0.0'f32
  if target.hasCategory(EntityCategory(2)):
    if self.enchantType == 11:
      if target.hasFamily("arthropod"):
        bonus = 2.5'f32
    elif self.enchantType == 10:
      if target.hasFamily("undead"):
        bonus = 2.5'f32
    elif self.enchantType == 9:
      bonus = 1.25'f32
  float32(level) * bonus

proc doPostAttack(self: MeleeWeaponEnchant, attacker: Mob, target: Mob, level: int32) {.impl: "meleeweaponenchant_doPostAttack".} =
  if target.isAlive():
    if self.enchantType == 13:
      if not target.fireImmune:
        target.setOnFire(level shl 2)
    elif self.enchantType == 11:
      if target.hasCategory(EntityCategory(0x2000)):
        var duration = 0x14'i32
        if level != 0:
          duration = int32(EnchantUtils.mSharedRandom.genrand_int32() mod uint32(level * 10)) + 0x14
        target.addEffect(initMobEffectInstance(MobEffect.MOVEMENT_SLOWDOWN.getId(), duration))

proc isMeleeDamageEnchant(self: MeleeWeaponEnchant): bool {.impl: "meleeweaponenchant_isMeleeDamageEnchant".} = true

proc destruct(self: MeleeWeaponEnchant) {.impl: "meleeweaponenchant_destruct".} = Enchant_destruct(self)
