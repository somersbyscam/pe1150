import api
import game/components/componentstypes

proc apply(self: EnchantWithLevelsFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "enchantwithlevelsfunction_apply".} =
  let cost = self.levels.getInt(random)
  EnchantUtils.randomlyEnchant(item, cost, 0, self.treasure)

proc deserialize(T: typedesc[EnchantWithLevelsFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "enchantwithlevelsfunction_deserialize".} =
  var bounds: RandomValueBounds
  bounds.deserialize(json["levels"])
  let treasure = json["treasure"].asBool(false)
  EnchantWithLevelsFunction(conditions: move(conditions), levels: bounds, treasure: treasure)

proc destruct(self: EnchantWithLevelsFunction) {.impl: "enchantwithlevelsfunction_destruct".} =
  LootItemFunction_destruct(self)
