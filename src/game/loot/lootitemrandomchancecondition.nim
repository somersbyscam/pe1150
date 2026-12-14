import api
import game/components/componentstypes

proc construct(self: LootItemRandomChanceCondition, chance: float32) {.impl: "lootitemrandomchancecondition_construct".} =
  self.chance = chance

proc applies(self: LootItemRandomChanceCondition, random: var Random, context: var LootTableContext): bool {.impl: "lootitemrandomchancecondition_applies".} =
  not (float32(float64(random.genrand_int32()) * 2.3283064365386963e-10) >= self.chance)

proc deserialize(T: typedesc[LootItemRandomChanceCondition], json: JsonValue): LootItemCondition {.impl: "lootitemrandomchancecondition_deserialize".} =
  newLootItemRandomChanceCondition(json["chance"].asFloat(0.0'f32))

proc destruct(self: LootItemRandomChanceCondition) {.impl: "lootitemrandomchancecondition_destruct".} =
  discard
