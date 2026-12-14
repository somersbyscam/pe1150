import api

proc construct(self: FrostWalkerEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "frostwalkerenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: FrostWalkerEnchant, level: int32): int32 {.impl: "frostwalkerenchant_getMinCost".} = level * 10

proc getMaxCost(self: FrostWalkerEnchant, level: int32): int32 {.impl: "frostwalkerenchant_getMaxCost".} = self.getMinCost(level) + 0xf

proc getMaxLevel(self: FrostWalkerEnchant): int32 {.impl: "frostwalkerenchant_getMaxLevel".} = 2

proc isTreasureOnly(self: FrostWalkerEnchant): bool {.impl: "frostwalkerenchant_isTreasureOnly".} = true

proc destruct(self: FrostWalkerEnchant) {.impl: "frostwalkerenchant_destruct".} = Enchant_destruct(self)
