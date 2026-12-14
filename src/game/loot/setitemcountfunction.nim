import api
import game/components/componentstypes

proc apply(self: SetItemCountFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "setitemcountfunction_apply".} =
  let id = item.getId()
  let count = self.count.getInt(random)
  let aux = int32(int16(item.getAuxValue()))
  item.init(id, count, aux)

proc deserialize(T: typedesc[SetItemCountFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "setitemcountfunction_deserialize".} =
  var bounds: RandomValueBounds
  bounds.deserialize(json["count"])
  SetItemCountFunction(conditions: move(conditions), count: bounds)

proc destruct(self: SetItemCountFunction) {.impl: "setitemcountfunction_destruct".} =
  LootItemFunction_destruct(self)
