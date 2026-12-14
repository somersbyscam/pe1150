import api

proc createItem(self: EmptyLootItem, items: var seq[ItemInstance], random: var Random, context: var LootTableContext): bool {.impl: "emptylootitem_createItem".} =
  false

proc destruct(self: EmptyLootItem) {.impl: "emptylootitem_destruct".} =
  LootPoolEntry_destruct(self)
