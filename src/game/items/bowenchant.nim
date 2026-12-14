import api

proc construct(self: BowEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "bowenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: BowEnchant, level: int32): int32 {.impl: "bowenchant_getMinCost".} =
  const base = [1'i32, 12, 20, 20]
  const perLevel = [10'i32, 20, 0, 0]
  var b = -1'i32
  var p = -1'i32
  if uint32(self.enchantType - 19) < 4'u32:
    b = base[self.enchantType - 19]
    p = perLevel[self.enchantType - 19]
  (level - 1) * p + b

proc getMaxCost(self: BowEnchant, level: int32): int32 {.impl: "bowenchant_getMaxCost".} =
  const span = [15'i32, 25, 30, 30]
  var s = -1'i32
  if uint32(self.enchantType - 19) < 4'u32:
    s = span[self.enchantType - 19]
  self.getMinCost(level) + s

proc getMaxLevel(self: BowEnchant): int32 {.impl: "bowenchant_getMaxLevel".} =
  const maxLevel = [5'i32, 2, 1, 1]
  if uint32(self.enchantType - 19) < 4'u32:
    return maxLevel[self.enchantType - 19]
  -1

proc destruct(self: BowEnchant) {.impl: "bowenchant_destruct".} = Enchant_destruct(self)
