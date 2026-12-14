import api

proc construct(self: DiggingEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "diggingenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: DiggingEnchant, level: int32): int32 {.impl: "diggingenchant_getMinCost".} =
  const base = [1'i32, 15, 5]
  const perLevel = [10'i32, 0, 8]
  var b = -1'i32
  var p = -1'i32
  if uint32(self.enchantType - 15) < 3'u32:
    b = base[self.enchantType - 15]
    p = perLevel[self.enchantType - 15]
  (level - 1) * p + b

proc getMaxCost(self: DiggingEnchant, level: int32): int32 {.impl: "diggingenchant_getMaxCost".} = Enchant_getMinCost(self, level) + 0x32

proc getMaxLevel(self: DiggingEnchant): int32 {.impl: "diggingenchant_getMaxLevel".} =
  const maxLevel = [5'i32, 1, 3]
  if uint32(self.enchantType - 15) < 3'u32:
    return maxLevel[self.enchantType - 15]
  -1

proc destruct(self: DiggingEnchant) {.impl: "diggingenchant_destruct".} = Enchant_destruct(self)
