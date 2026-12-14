import api

proc construct(self: EnchantedBookItem, name: string, id: int32) {.impl: "enchantedbookitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.maxStackSize = 1

proc getEnchantSlot(self: EnchantedBookItem): int32 {.impl: "enchantedbookitem_getEnchantSlot".} = 0x7fff

proc getEnchantValue(self: EnchantedBookItem): int32 {.impl: "enchantedbookitem_getEnchantValue".} = 1

proc isGlint(self: EnchantedBookItem, inst: ItemInstance): bool {.impl: "enchantedbookitem_isGlint".} = true

proc buildDescriptionName(self: EnchantedBookItem, inst: ItemInstance): string {.impl: "enchantedbookitem_buildDescriptionName".} = Item_buildDescriptionName(self, inst)

proc destruct(self: EnchantedBookItem) {.impl: "enchantedbookitem_destruct".} = Item_destruct(self)
