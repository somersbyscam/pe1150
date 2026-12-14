import api
import std/strutils
import game/components/componentstypes

proc createItem(self: LootTableReference, items: var seq[ItemInstance], random: var Random, context: var LootTableContext): bool {.impl: "loottablereference_createItem".} =
  let packs = context.getLevel().getServerResourcePackManager()
  let table = context.getLevel().getLootTables().lookupByName(self.name, packs)
  if table != nil:
    let created = table.getRandomItems(random, context)
    if created.len != 0:
      items.add(created)
      return true
  false

proc deserialize(T: typedesc[LootTableReference], json: JsonValue, weight: int32, quality: int32, conditions: var seq[LootItemCondition]): LootPoolEntry {.impl: "loottablereference_deserialize".} =
  var name = json["name"].asString("")
  let colon = name.rfind(':')
  if colon != -1:
    name = name.substr(colon + 1)
  LootTableReference(weight: weight, quality: quality, conditions: move(conditions), name: name)

proc destruct(self: LootTableReference) {.impl: "loottablereference_destruct".} =
  self.name = ""
  self.subTable = nil
  self.conditions = @[]
