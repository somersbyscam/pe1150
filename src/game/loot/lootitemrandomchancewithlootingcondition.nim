import api
import game/components/componentstypes

proc construct(self: LootItemRandomChanceWithLootingCondition, chance: float32, lootingMultiplier: float32) {.impl: "lootitemrandomchancewithlootingcondition_construct".} =
  self.chance = chance
  self.lootingMultiplier = lootingMultiplier

proc applies(self: LootItemRandomChanceWithLootingCondition, random: var Random, context: var LootTableContext): bool {.impl: "lootitemrandomchancewithlootingcondition_applies".} =
  let killer = context.getKillerEntity()
  var level = 0.0'f32
  if killer.hasCategory(EntityCategory(2)):
    level = float32(EnchantUtils.getBestEnchantLevel(0xe, Mob(context.getKillerEntity()), EquipmentFilter(4)))
  not (float32(float64(random.genrand_int32()) * 2.3283064365386963e-10) >= level * self.lootingMultiplier + self.chance)

proc deserialize(T: typedesc[LootItemRandomChanceWithLootingCondition], json: JsonValue): LootItemCondition {.impl: "lootitemrandomchancewithlootingcondition_deserialize".} =
  let chance = json["chance"].asFloat(0.0'f32)
  let multiplier = json["looting_multiplier"].asFloat(0.0'f32)
  newLootItemRandomChanceWithLootingCondition(chance, multiplier)

proc destruct(self: LootItemRandomChanceWithLootingCondition) {.impl: "lootitemrandomchancewithlootingcondition_destruct".} =
  discard
