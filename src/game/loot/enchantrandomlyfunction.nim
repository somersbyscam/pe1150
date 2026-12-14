import api
import game/components/componentstypes

proc apply(self: EnchantRandomlyFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "enchantrandomlyfunction_apply".} =
  let cost = cast[int32](random.genrand_int32() mod 0x1e'u32)
  EnchantUtils.randomlyEnchant(item, cost, int32(self.treasure), false)

proc deserialize(T: typedesc[EnchantRandomlyFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "enchantrandomlyfunction_deserialize".} =
  let treasure = json["treasure"].asBool(false)
  EnchantRandomlyFunction(conditions: move(conditions), treasure: treasure)

proc destruct(self: EnchantRandomlyFunction) {.impl: "enchantrandomlyfunction_destruct".} =
  self.enchantments = @[]
  LootItemFunction_destruct(self)
