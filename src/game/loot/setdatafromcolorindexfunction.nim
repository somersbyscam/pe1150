import api
import game/components/componentstypes

proc apply(self: SetDataFromColorIndexFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "setdatafromcolorindexfunction_apply".} =
  if not item.isDamageableItem():
    let color = context.getThisEntity().getColor()
    item.setAuxValue(int16(cast[uint8](color)))

proc deserialize(T: typedesc[SetDataFromColorIndexFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "setdatafromcolorindexfunction_deserialize".} =
  SetDataFromColorIndexFunction(conditions: move(conditions))

proc destruct(self: SetDataFromColorIndexFunction) {.impl: "setdatafromcolorindexfunction_destruct".} =
  LootItemFunction_destruct(self)
