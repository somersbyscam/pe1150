import api
import game/components/componentstypes

proc addRandomItem(self: LootPool, items: var seq[ItemInstance], random: var Random, context: var LootTableContext) {.impl: "lootpool_addRandomItem".} =
  if self.entries.len == 0:
    return
  var total = 0'i32
  var usable: seq[LootPoolEntry]
  for entry in self.entries:
    if LootItemConditions.allApply(entry.getConditions(), random, context):
      let weight = entry.getWeight(context.getLuck())
      if 0 < weight:
        usable.add(entry)
        total = total +% weight
  if total != 0 and usable.len != 0:
    var roll = random.genrand_int32() mod cast[uint32](total)
    for entry in usable:
      roll = roll - cast[uint32](entry.getWeight(context.getLuck()))
      if cast[int32](roll) < 0:
        entry.createItemChain(items, random, context)
        break

proc addTier(self: LootPool, items: var seq[ItemInstance], random: var Random, context: var LootTableContext, tier: int32) {.impl: "lootpool_addTier".} =
  if -1 < tier and tier < int32(self.entries.len):
    self.entries[tier].createItemChain(items, random, context)

proc addRandomItems(self: LootPool, items: var seq[ItemInstance], random: var Random, context: var LootTableContext) {.impl: "lootpool_addRandomItems".} =
  if not LootItemConditions.allApply(self.conditions, random, context):
    return
  if self.tiers == nil:
    let rolls = self.rolls.getInt(random)
    let bonus = self.bonusRolls.getFloat(random)
    let scaled = context.getLuck() * bonus
    let truncated = ftoi(scaled)
    var count = rolls +% truncated
    if scaled < float32(truncated):
      count = count -% 1
    if 0 < count:
      while count != 0:
        self.addRandomItem(items, random, context)
        dec count
  else:
    let range = cast[uint32](self.tiers.initialRange)
    var index = 0'u32
    if range != 0:
      index = random.genrand_int32() mod range
    var i = 0'i32
    while i < self.tiers.bonusRolls:
      index = index + uint32(not (float32(float64(random.genrand_int32()) * 2.3283064365386963e-10) >= self.tiers.bonusChance))
      inc i
    let tier = cast[int32](index)
    if -1 < tier and tier < int32(self.entries.len):
      self.entries[tier].createItemChain(items, random, context)

proc deserialize(self: LootPool, json: JsonValue) {.impl: "lootpool_deserialize".} =
  self.rolls.deserialize(json["rolls"])
  if json.isMember("bonus_rolls"):
    self.bonusRolls.deserialize(json["bonus_rolls"])
  if json.isMember("conditions"):
    self.conditions = LootItemConditions.deserialize(json["conditions"])
  if json.isMember("tiers"):
    self.tiers = LootPoolTiers.deserialize(json["tiers"])
  for entry in json["entries"]:
    self.entries.add(LootPoolEntry.deserialize(entry))
