import api
import game/components/componentstypes

proc getConditions(self: LootPoolEntry): seq[LootItemCondition] {.impl: "lootpoolentry_getConditions".} =
  self.conditions

proc getWeight(self: LootPoolEntry, luck: float32): int32 {.impl: "lootpoolentry_getWeight".} =
  let f = float32(self.quality) * luck + float32(self.weight)
  result = ftoi(f)
  if f < float32(result):
    result = result -% 1
  if result < 0:
    result = 0

proc createItemChain(self: LootPoolEntry, items: var seq[ItemInstance], random: var Random, context: var LootTableContext) {.impl: "lootpoolentry_createItemChain".} =
  if self.createItem(items, random, context) and self.subTable != nil:
    discard self.subTable.createItem(items, random, context)

proc deserialize(T: typedesc[LootPoolEntry], json: JsonValue): LootPoolEntry {.impl: "lootpoolentry_deserialize".} =
  let weight = json["weight"].asInt(1)
  let quality = json["quality"].asInt(0)
  var conditions: seq[LootItemCondition]
  if json.isMember("conditions"):
    conditions = LootItemConditions.deserialize(json["conditions"])
  let kind = json["type"].asString("")
  if kind == "item":
    result = LootItem.deserialize(json, weight, quality, conditions)
  elif kind == "loot_table":
    result = LootTableReference.deserialize(json, weight, quality, conditions)
  elif kind == "empty":
    result = EmptyLootItem(weight: weight, quality: quality, conditions: move(conditions))
  if json.isMember("pools"):
    result.subTable = LootTableEntry.deserialize(json)

proc destruct(self: LootPoolEntry) {.impl: "lootpoolentry_destruct".} =
  self.subTable = nil
  self.conditions = @[]
