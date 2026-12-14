import api

proc construct(self: var EnchantmentInstance) {.impl: "enchantmentinstance_construct".} =
  self.enchantType = 0x1c
  self.level = 0

proc construct(self: var EnchantmentInstance, enchantType: int32, level: int32) {.impl: "enchantmentinstance_constructV2".} =
  self.enchantType = enchantType
  self.level = level

proc getEnchantType(self: EnchantmentInstance): int32 {.impl: "enchantmentinstance_getEnchantType".} = self.enchantType

proc setEnchantType(self: var EnchantmentInstance, enchantType: int32) {.impl: "enchantmentinstance_setEnchantType".} =
  self.enchantType = enchantType

proc getEnchantLevel(self: EnchantmentInstance): int32 {.impl: "enchantmentinstance_getEnchantLevel".} = self.level

proc setEnchantLevel(self: var EnchantmentInstance, level: int32) {.impl: "enchantmentinstance_setEnchantLevel".} =
  self.level = level
