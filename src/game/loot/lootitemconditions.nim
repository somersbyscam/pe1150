import api
import game/components/componentstypes

proc allApply(T: typedesc[LootItemConditions], conditions: seq[LootItemCondition], random: var Random, context: var LootTableContext): bool {.impl: "lootitemconditions_allApply".} =
  for condition in conditions:
    if not condition.applies(random, context):
      return false
  true

proc deserialize(T: typedesc[LootItemConditions], json: JsonValue): seq[LootItemCondition] {.impl: "lootitemconditions_deserialize".} =
  if not json.isNull():
    for entry in json:
      let condition = LootItemCondition.deserialize(entry)
      if condition != nil:
        result.add(condition)
