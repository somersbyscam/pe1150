import api
import game/components/componentstypes

proc construct(self: LootItemRandomChanceWithSpecialModifierCondition, chance: float32) {.impl: "lootitemrandomchancewithspecialmodifiercondition_construct".} =
  self.chance = chance

proc applies(self: LootItemRandomChanceWithSpecialModifierCondition, random: var Random, context: var LootTableContext): bool {.impl: "lootitemrandomchancewithspecialmodifiercondition_applies".} =
  let roll = float64(random.genrand_int32()) * 2.3283064365386963e-10
  let multiplier = context.getLevel().getSpecialMultiplier(context.getThisEntity().getDimensionId())
  not (float32(roll) >= self.chance * multiplier)

proc deserialize(T: typedesc[LootItemRandomChanceWithSpecialModifierCondition], json: JsonValue): LootItemCondition {.impl: "lootitemrandomchancewithspecialmodifiercondition_deserialize".} =
  LootItemRandomChanceWithSpecialModifierCondition(chance: json["max_chance"].asFloat(0.0'f32))

proc destruct(self: LootItemRandomChanceWithSpecialModifierCondition) {.impl: "lootitemrandomchancewithspecialmodifiercondition_destruct".} =
  discard
