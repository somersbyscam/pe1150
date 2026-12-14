import api
import std/strutils
import game/components/componentstypes

proc createItem(self: LootItem, items: var seq[ItemInstance], random: var Random, context: var LootTableContext): bool {.impl: "lootitem_createItem".} =
  if self.item == nil:
    return false
  var stack = initItemInstance(self.item)
  for function in self.functions:
    if LootItemConditions.allApply(function.getConditions(), random, context):
      function.apply(stack, random, context)
  var left = int32(stack.count)
  let limit = int32(stack.getMaxStackSize())
  if stack.count == 0:
    return false
  if left < limit:
    items.add(stack)
  else:
    while true:
      var part = initItemInstance(stack)
      var n = left
      if limit <= left:
        n = limit
      part.set(n)
      items.add(part)
      left -= n
      if not (0 < left):
        break
  true

proc deserialize(T: typedesc[LootItem], json: JsonValue, weight: int32, quality: int32, conditions: var seq[LootItemCondition]): LootPoolEntry {.impl: "lootitem_deserialize".} =
  var name = json["name"].asString("")
  let colon = name.rfind(':')
  if colon != -1:
    name = name.substr(colon + 1)
  let item = Item.lookupByName(name, true)
  let functions = LootItemFunctions.deserialize(json["functions"])
  LootItem(weight: weight, quality: quality, conditions: move(conditions), item: item, functions: functions)

proc destruct(self: LootItem) {.impl: "lootitem_destruct".} =
  self.functions = @[]
  LootPoolEntry_destruct(self)
