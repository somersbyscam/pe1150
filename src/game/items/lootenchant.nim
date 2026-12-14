import api

proc construct(self: LootEnchant, enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32) {.impl: "lootenchant_construct".} =
  construct(Enchant(self), enchantType, frequency, stringId, description, primarySlots, secondarySlots)

proc getMinCost(self: LootEnchant, level: int32): int32 {.impl: "lootenchant_getMinCost".} = level * 9 + 6

proc getMaxCost(self: LootEnchant, level: int32): int32 {.impl: "lootenchant_getMaxCost".} = Enchant_getMinCost(self, level) + 0x32

proc getMaxLevel(self: LootEnchant): int32 {.impl: "lootenchant_getMaxLevel".} = 3

proc destruct(self: LootEnchant) {.impl: "lootenchant_destruct".} = Enchant_destruct(self)
