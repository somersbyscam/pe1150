import api
import game/components/componentstypes

proc construct(self: LootItemRandomDifficultyChanceCondition, json: JsonValue) {.impl: "lootitemrandomdifficultychancecondition_construct".} =
  self.chances = newSeq[float32](4)
  let fallback = json["default_chance"].asFloat(0.0'f32)
  self.chances[0] = json["peaceful"].asFloat(fallback)
  self.chances[1] = json["easy"].asFloat(fallback)
  self.chances[2] = json["normal"].asFloat(fallback)
  self.chances[3] = json["hard"].asFloat(fallback)

proc applies(self: LootItemRandomDifficultyChanceCondition, random: var Random, context: var LootTableContext): bool {.impl: "lootitemrandomdifficultychancecondition_applies".} =
  let roll = float64(random.genrand_int32()) * 2.3283064365386963e-10
  not (float32(roll) >= self.chances[int(context.getLevel().getDifficulty())])

proc deserialize(T: typedesc[LootItemRandomDifficultyChanceCondition], json: JsonValue): LootItemCondition {.impl: "lootitemrandomdifficultychancecondition_deserialize".} =
  newLootItemRandomDifficultyChanceCondition(json)

proc destruct(self: LootItemRandomDifficultyChanceCondition) {.impl: "lootitemrandomdifficultychancecondition_destruct".} =
  self.chances = @[]
