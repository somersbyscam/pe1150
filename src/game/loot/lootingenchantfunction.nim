import api
import gamemath
import game/components/componentstypes

proc apply(self: LootingEnchantFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "lootingenchantfunction_apply".} =
  if context.getKillerEntity() == nil:
    return
  if not context.getKillerEntity().hasCategory(EntityCategory(2)):
    return
  let killer = context.getKillerEntity()
  if killer == nil:
    return
  let level = EnchantUtils.getBestEnchantLevel(0xe, Mob(killer), EquipmentFilter(4))
  if level != 0:
    let factor = self.count.getFloat(random)
    let id = item.getId()
    let count = int32(item.count)
    let extra = ftoi(round(float32(level) * factor))
    let aux = int32(int16(item.getAuxValue()))
    item.init(id, extra +% count, aux)

proc deserialize(T: typedesc[LootingEnchantFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "lootingenchantfunction_deserialize".} =
  var bounds: RandomValueBounds
  bounds.deserialize(json["count"])
  LootingEnchantFunction(conditions: move(conditions), count: bounds)

proc destruct(self: LootingEnchantFunction) {.impl: "lootingenchantfunction_destruct".} =
  LootItemFunction_destruct(self)
