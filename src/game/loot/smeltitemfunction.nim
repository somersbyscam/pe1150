import api
import game/components/componentstypes

proc apply(self: SmeltItemFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "smeltitemfunction_apply".} =
  if context.getThisEntity().isOnFire():
    let cooked = FurnaceRecipes.getInstance()[].getResult(item)
    if not cooked.isNull():
      let id = int32(cooked.item.id)
      let count = int32(item.count)
      let aux = int32(int16(item.getAuxValue()))
      item.init(id, count, aux)

proc deserialize(T: typedesc[SmeltItemFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "smeltitemfunction_deserialize".} =
  SmeltItemFunction(conditions: move(conditions))

proc destruct(self: SmeltItemFunction) {.impl: "smeltitemfunction_destruct".} =
  LootItemFunction_destruct(self)
