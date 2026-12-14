import api

proc construct(self: CarrotOnAStickItem, name: string, id: int32) {.impl: "carrotonastickitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.mirrored = true
  discard Item_setMaxStackSize(self, 1)
  discard self.setMaxDamage(0x1a)

proc getEnchantSlot(self: CarrotOnAStickItem): int32 {.impl: "carrotonastickitem_getEnchantSlot".} = 0x2000

proc getEnchantValue(self: CarrotOnAStickItem): int32 {.impl: "carrotonastickitem_getEnchantValue".} = 1

proc destruct(self: CarrotOnAStickItem) {.impl: "carrotonastickitem_destruct".} = Item_destruct(self)

proc isHandEquipped(self: CarrotOnAStickItem): bool {.impl: "carrotonastickitem_isHandEquipped".} = true

proc requiresInteract(self: CarrotOnAStickItem): bool {.impl: "carrotonastickitem_requiresInteract".} = true

proc isMirroredArt(self: CarrotOnAStickItem): bool {.impl: "carrotonastickitem_isMirroredArt".} = self.mirrored
