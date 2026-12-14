import api
import game/components/componentstypes

proc apply(self: SetItemDamageFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "setitemdamagefunction_apply".} =
  if item.isDamageableItem():
    let remaining = 1.0'f32 - self.damage.getFloat(random)
    let value = float32(int16(item.getMaxDamage())) * remaining
    let truncated = ftoi(value)
    item.setAuxValue(cast[int16](truncated -% int32(value < float32(truncated))))

proc deserialize(T: typedesc[SetItemDamageFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "setitemdamagefunction_deserialize".} =
  var bounds: RandomValueBounds
  bounds.deserialize(json["damage"])
  SetItemDamageFunction(conditions: move(conditions), damage: bounds)

proc destruct(self: SetItemDamageFunction) {.impl: "setitemdamagefunction_destruct".} =
  LootItemFunction_destruct(self)
