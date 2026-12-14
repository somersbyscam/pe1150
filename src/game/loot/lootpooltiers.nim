import api
import game/components/componentstypes

proc deserialize(T: typedesc[LootPoolTiers], json: JsonValue): ref LootPoolTiers {.impl: "lootpooltiers_deserialize".} =
  new(result)
  result.initialRange = json["initial_range"].asInt(0)
  result.bonusRolls = json["bonus_rolls"].asInt(0)
  result.bonusChance = json["bonus_chance"].asFloat(0.0'f32)
