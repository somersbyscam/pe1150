import api
import std/strutils
import game/components/componentstypes

proc getConditions(self: LootItemFunction): seq[LootItemCondition] {.impl: "lootitemfunction_getConditions".} =
  self.conditions

proc deserialize(T: typedesc[LootItemFunction], json: JsonValue): LootItemFunction {.impl: "lootitemfunction_deserialize".} =
  var conditions: seq[LootItemCondition]
  var name = json["function"].asString("")
  let colon = name.rfind(':')
  if colon != -1:
    name = name.substr(colon + 1)
  case name
  of "set_count": SetItemCountFunction.deserialize(json, conditions)
  of "set_data": SetItemDataFunction.deserialize(json, conditions)
  of "set_damage": SetItemDamageFunction.deserialize(json, conditions)
  of "looting_enchant": LootingEnchantFunction.deserialize(json, conditions)
  of "enchant_with_levels": EnchantWithLevelsFunction.deserialize(json, conditions)
  of "enchant_book_for_trading": EnchantBookForTradingFunction.deserialize(json, conditions)
  of "enchant_randomly": EnchantRandomlyFunction.deserialize(json, conditions)
  of "furnace_smelt": SmeltItemFunction.deserialize(json, conditions)
  of "set_data_from_color_index": SetDataFromColorIndexFunction.deserialize(json, conditions)
  of "enchant_random_gear": EnchantRandomEquipmentFunction.deserialize(json, conditions)
  of "random_aux_value": RandomAuxValueFunction.deserialize(json, conditions)
  of "exploration_map": ExplorationMapFunction.deserialize(json, conditions)
  else: nil

proc destruct(self: LootItemFunction) {.impl: "lootitemfunction_destruct".} =
  self.conditions = @[]

proc apply(self: LootItemFunction, item: var ItemInstance, random: var Random, trade: Trade, context: var LootTableContext): int32 {.impl: "lootitemfunction_apply".} =
  self.apply(item, random, context)
  0
