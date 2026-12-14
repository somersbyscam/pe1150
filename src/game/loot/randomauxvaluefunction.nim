import api
import game/components/componentstypes

proc apply(self: RandomAuxValueFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "randomauxvaluefunction_apply".} =
  item.setAuxValue(cast[int16](self.values.getInt(random)))

proc deserialize(T: typedesc[RandomAuxValueFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "randomauxvaluefunction_deserialize".} =
  var bounds: RandomValueBounds
  bounds.deserialize(json["values"])
  RandomAuxValueFunction(conditions: move(conditions), values: bounds)

proc destruct(self: RandomAuxValueFunction) {.impl: "randomauxvaluefunction_destruct".} =
  LootItemFunction_destruct(self)
