import gamemath
import api

proc construct(self: ProtectionEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "protectionenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: ProtectionEnchant, level: int32): int32 {.impl: "protectionenchant_getMinCost".} =
  const base = [1'i32, 10, 5, 5, 3, 10]
  const perLevel = [11'i32, 8, 6, 8, 6, 20]
  var b = -1'i32
  var p = -1'i32
  if cast[uint32](self.enchantType) < 6'u32:
    b = base[self.enchantType]
    p = perLevel[self.enchantType]
  (level -% 1) *% p +% b

proc getMaxCost(self: ProtectionEnchant, level: int32): int32 {.impl: "protectionenchant_getMaxCost".} =
  const span = [20'i32, 12, 10, 12, 15]
  if self.enchantType == 5:
    return Enchant_getMinCost(self, level) +% 0x32
  let m = self.getMinCost(level)
  var s = -1'i32
  if cast[uint32](self.enchantType) < 5'u32:
    s = span[self.enchantType]
  s +% m

proc getLevelCostSpanByType(self: ProtectionEnchant): int32 {.impl: "protectionenchant_getLevelCostSpanByType".} =
  const span = [20'i32, 12, 10, 12, 15]
  if cast[uint32](self.enchantType) < 5'u32:
    return span[self.enchantType]
  -1

proc getMaxLevel(self: ProtectionEnchant): int32 {.impl: "protectionenchant_getMaxLevel".} =
  if self.enchantType != 5:
    return 4
  3

proc getDamageProtection(self: ProtectionEnchant, level: int32, source: EntityDamageSource): int32 {.impl: "protectionenchant_getDamageProtection".} =
  let cause = cast[uint32](int32(source.getCause()))
  if cause == 0x10:
    return 0
  let orOne = cause or 1
  if orOne == 0xd:
    return 0
  var factor = 0.0'f32
  case self.enchantType
  of 0:
    var f = 0.0'f32
    if cause != 1:
      f = 0.75'f32
    factor = 0.0'f32
    if cause != 4:
      factor = f
  of 1:
    var f = 1.25'f32
    if orOne != 7:
      f = 0.0'f32
    factor = 1.25'f32
    if cause != 0x16:
      factor = f
  of 2:
    if cause == 5:
      factor = 2.5'f32
  of 3:
    if orOne == 0xb:
      factor = 1.5'f32
  of 4:
    if cause == 3:
      factor = 1.5'f32
  else:
    discard
  ftoi(floor(((float32(level *% level) + 6.0'f32) * 0.33333334'f32) * factor))

proc doPostHurt(self: ProtectionEnchant, inst: var ItemInstance, victim: Mob, attacker: Mob, level: int32) {.impl: "protectionenchant_doPostHurt".} =
  if self.enchantType == 5:
    let roll = float32(float64(EnchantUtils.mSharedRandom.genrand_int32()) * 2.3283064365386963e-10)
    let chance = float32(level) * ProtectionEnchant.THORNS_CHANCE_PER_LEVEL
    if not (roll >= chance):
      if attacker.isAlive():
        let source = newEntityDamageSource(EntityDamageCause(0x12))
        var dmg = level - 10
        if level < 0xb:
          dmg = int32(EnchantUtils.mSharedRandom.genrand_int32() and 3) + 1
        discard attacker.hurt(source, dmg, true, false)
        attacker.getLevel().broadcastSoundEvent(attacker.getRegion(), LevelSoundEvent(0x49), attacker.getAttachPos(EntityLocation(1)), -1, EntityType(1), false, false)
    if inst.valid:
      inst.hurtAndBreak(if not (roll >= chance): 3 else: 1, victim)

proc getThornsDamage(self: ProtectionEnchant, level: int32): int32 {.impl: "protectionenchant_getThornsDamage".} =
  if level < 0xb:
    return int32(EnchantUtils.mSharedRandom.genrand_int32() and 3) + 1
  level - 10

proc isProtectionEnchant(self: ProtectionEnchant): bool {.impl: "protectionenchant_isProtectionEnchant".} = true

proc destruct(self: ProtectionEnchant) {.impl: "protectionenchant_destruct".} = Enchant_destruct(self)
