import api
import game/components/componentstypes

proc deserialize(T: typedesc[LootItemCondition], json: JsonValue): LootItemCondition {.impl: "lootitemcondition_deserialize".} =
  case json["condition"].asString("")
  of "killed_by_player": LootItemKilledByPlayerCondition.deserialize(json)
  of "random_chance": LootItemRandomChanceCondition.deserialize(json)
  of "random_difficulty_chance": LootItemRandomDifficultyChanceCondition.deserialize(json)
  of "random_chance_with_looting": LootItemRandomChanceWithLootingCondition.deserialize(json)
  of "random_regional_difficulty_chance": LootItemRandomChanceWithSpecialModifierCondition.deserialize(json)
  else: nil

proc destruct(self: LootItemCondition) {.impl: "lootitemcondition_destruct".} =
  discard
