import api

proc construct(self: SwimEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "swimenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: SwimEnchant, level: int32): int32 {.impl: "swimenchant_getMinCost".} =
  if cast[uint32](self.enchantType -% 6) < 2:
    return level *% 10
  if self.enchantType == 8:
    return 1
  -1

proc getMaxCost(self: SwimEnchant, level: int32): int32 {.impl: "swimenchant_getMaxCost".} =
  const mult = [30'i32, 10, 40]
  var m = -1'i32
  if cast[uint32](self.enchantType -% 6) < 3'u32:
    m = mult[self.enchantType -% 6]
  self.getMinCost(level) *% m

proc getMaxLevel(self: SwimEnchant): int32 {.impl: "swimenchant_getMaxLevel".} =
  const maxLevel = [3'i32, 3, 1]
  if cast[uint32](self.enchantType -% 6) < 3'u32:
    return maxLevel[self.enchantType -% 6]
  -1

proc destruct(self: SwimEnchant) {.impl: "swimenchant_destruct".} = Enchant_destruct(self)
