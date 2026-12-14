import api
import game/components/componentstypes

proc apply(self: SetItemDataFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "setitemdatafunction_apply".} =
  if not item.isDamageableItem():
    item.setAuxValue(cast[int16](self.data.getInt(random)))

proc deserialize(T: typedesc[SetItemDataFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "setitemdatafunction_deserialize".} =
  var bounds: RandomValueBounds
  bounds.deserialize(json["data"])
  SetItemDataFunction(conditions: move(conditions), data: bounds)

proc destruct(self: SetItemDataFunction) {.impl: "setitemdatafunction_destruct".} =
  LootItemFunction_destruct(self)
