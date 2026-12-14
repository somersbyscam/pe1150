import api
import game/components/componentstypes

proc apply(self: EnchantBookForTradingFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "enchantbookfortradingfunction_apply".} =
  let total = uint32(Enchant.mEnchants.len)
  var index = 0'u32
  if total != 0:
    index = random.genrand_int32() mod total
  let enchant = Enchant.mEnchants[int(index)]
  let low = enchant.getMinLevel()
  let span = cast[uint32](enchant.getMaxLevel() +% 1 -% low)
  var extra = 0'u32
  if span != 0:
    extra = random.genrand_int32() mod span
  discard EnchantUtils.applyEnchant(item, initEnchantmentInstance(int32(index), cast[int32](extra) +% low))

proc apply(self: EnchantBookForTradingFunction, item: var ItemInstance, random: var Random, trade: Trade, context: var LootTableContext): int32 {.impl: "enchantbookfortradingfunction_applyV2".} =
  let total = uint32(Enchant.mEnchants.len)
  var index = 0'u32
  if total != 0:
    index = random.genrand_int32() mod total
  let enchant = Enchant.mEnchants[int(index)]
  let low = enchant.getMinLevel()
  let span = cast[uint32](enchant.getMaxLevel() +% 1 -% low)
  var extra = 0'u32
  if span != 0:
    extra = random.genrand_int32() mod span
  let level = cast[int32](extra) +% low
  var cost = cast[int32](random.genrand_int32() mod cast[uint32](level *% 10 +% 5)) +% 2 +% level *% 3
  discard EnchantUtils.applyEnchant(item, initEnchantmentInstance(int32(index), level))
  if enchant.isTreasureOnly():
    cost = cost +% cost
    if 0x40 < cost:
      cost = 0x40
  cost

proc deserialize(T: typedesc[EnchantBookForTradingFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "enchantbookfortradingfunction_deserialize".} =
  let function = EnchantBookForTradingFunction(conditions: move(conditions))
  function.unk10 = json["base_cost"].asInt(2)
  function.unk1c = json["per_level_cost"].asInt(3)
  function.unk14 = json["base_random_cost"].asInt(5)
  function.unk18 = json["per_level_random_cost"].asInt(10)
  function

proc destruct(self: EnchantBookForTradingFunction) {.impl: "enchantbookfortradingfunction_destruct".} =
  LootItemFunction_destruct(self)
