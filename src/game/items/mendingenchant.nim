import api

proc construct(self: MendingEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "mendingenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: MendingEnchant, level: int32): int32 {.impl: "mendingenchant_getMinCost".} = level * 0x19

proc getMaxCost(self: MendingEnchant, level: int32): int32 {.impl: "mendingenchant_getMaxCost".} = self.getMinCost(level) + 0x32

proc getMaxLevel(self: MendingEnchant): int32 {.impl: "mendingenchant_getMaxLevel".} = 1

proc isTreasureOnly(self: MendingEnchant): bool {.impl: "mendingenchant_isTreasureOnly".} = true

proc destruct(self: MendingEnchant) {.impl: "mendingenchant_destruct".} = Enchant_destruct(self)
