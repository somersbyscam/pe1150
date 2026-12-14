import api
import game/components/componentstypes

proc apply(self: EnchantRandomEquipmentFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "enchantrandomequipmentfunction_apply".} =
  let multiplier = context.getLevel().getSpecialMultiplier(context.getThisEntity().getDimensionId())
  if not (float32(float64(random.genrand_int32()) * 2.3283064365386963e-10) >= self.chance * multiplier):
    let roll = random.genrand_int32()
    EnchantUtils.randomlyEnchant(item, ftoi(float32(roll mod 0x12'u32) * multiplier + 5.0'f32), 0, false)

proc deserialize(T: typedesc[EnchantRandomEquipmentFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "enchantrandomequipmentfunction_deserialize".} =
  let chance = json["chance"].asFloat(0.0'f32)
  EnchantRandomEquipmentFunction(conditions: move(conditions), chance: chance)

proc destruct(self: EnchantRandomEquipmentFunction) {.impl: "enchantrandomequipmentfunction_destruct".} =
  LootItemFunction_destruct(self)
