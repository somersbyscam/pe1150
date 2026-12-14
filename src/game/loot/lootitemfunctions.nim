import api
import game/components/componentstypes

proc deserialize(T: typedesc[LootItemFunctions], json: JsonValue): seq[LootItemFunction] {.impl: "lootitemfunctions_deserialize".} =
  if not json.isNull():
    for entry in json:
      let function = LootItemFunction.deserialize(entry)
      if function != nil:
        result.add(function)
