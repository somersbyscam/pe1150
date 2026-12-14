import api
import game/components/componentstypes

proc createItem(self: LootTableEntry, items: var seq[ItemInstance], random: var Random, context: var LootTableContext): bool {.impl: "loottableentry_createItem".} =
  let created = self.table.getRandomItems(random, context)
  if created.len == 0:
    return false
  items.add(created)
  true

proc deserialize(T: typedesc[LootTableEntry], json: JsonValue): LootPoolEntry {.impl: "loottableentry_deserialize".} =
  let table = newLootTable("")
  table.deserialize(json)
  LootTableEntry(table: table)

proc destruct(self: LootTableEntry) {.impl: "loottableentry_destruct".} =
  self.table = nil
  self.subTable = nil
  self.conditions = @[]
