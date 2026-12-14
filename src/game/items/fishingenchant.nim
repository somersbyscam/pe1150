import api

proc construct(self: FishingEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "fishingenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: FishingEnchant, level: int32): int32 {.impl: "fishingenchant_getMinCost".} = level * 9 + 6

proc getMaxCost(self: FishingEnchant, level: int32): int32 {.impl: "fishingenchant_getMaxCost".} = Enchant_getMinCost(self, level) + 0x32

proc getMaxLevel(self: FishingEnchant): int32 {.impl: "fishingenchant_getMaxLevel".} = 3

proc destruct(self: FishingEnchant) {.impl: "fishingenchant_destruct".} = Enchant_destruct(self)
