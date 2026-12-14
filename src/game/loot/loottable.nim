import api
import game/components/componentstypes

proc construct(self: LootTable, dir: string) {.impl: "loottable_construct".} =
  self.dir = dir
  self.pools = @[]

proc getDir(self: LootTable): string {.impl: "loottable_getDir".} =
  self.dir

proc shuffleAndSplitItems(self: LootTable, items: var seq[ItemInstance], slotCount: int32, random: var Random) {.impl: "loottable_shuffleAndSplitItems".} =
  var pending: seq[ItemInstance]
  var i = 0
  while i < items.len:
    if items[i].count == 0:
      items.delete(i)
    elif items[i].count > 1:
      pending.add(items[i])
      items.delete(i)
    else:
      inc i
  if 0 < slotCount -% int32(items.len):
    while pending.len != 0:
      let pick = Math.nextInt(random, 0, int32(pending.len) -% 1)
      var first = initItemInstance(pending[pick])
      pending.delete(pick)
      let half = Math.nextInt(random, 1, int32(first.count shr 1))
      var second = initItemInstance(first)
      first.set(int32(first.count) -% half)
      second.set(half)
      if first.count < 2 or (random.genrand_int32() and 0x8000000'u32) == 0:
        items.add(first)
      else:
        pending.add(first)
      if second.count < 2 or (random.genrand_int32() and 0x8000000'u32) == 0:
        items.add(second)
      else:
        pending.add(second)
  items = pending & items

  for i in 1 ..< items.len:
    let j = int(lrand48() mod int32(i + 1))
    if i != j:
      swap(items[i], items[j])

proc getAvailableSlots(self: LootTable, container: Container, random: var Random): seq[int32] {.impl: "loottable_getAvailableSlots".} =
  let size = container.getContainerSize()
  var i = 0'i32
  while i < size:
    let item = container.getItem(i)
    if not item.valid or item.item == nil or item.isNull():
      result.add(i)
    inc i

  for i in 1 ..< result.len:
    let j = int(lrand48() mod int32(i + 1))
    if i != j:
      swap(result[i], result[j])

proc getRandomItems(self: LootTable, random: var Random, context: var LootTableContext): seq[ItemInstance] {.impl: "loottable_getRandomItems".} =
  if context.addVisitedTable(self):
    for pool in self.pools:
      pool.addRandomItems(result, random, context)
    context.removeVisitedTable(self)

proc fill(self: LootTable, container: Container, random: var Random, context: var LootTableContext) {.impl: "loottable_fill".} =
  var items = self.getRandomItems(random, context)
  var slots = self.getAvailableSlots(container, random)
  self.shuffleAndSplitItems(items, int32(slots.len), random)
  for item in items:
    if slots.len == 0:
      break
    container.setItem(slots[^1], item)
    slots.setLen(slots.len - 1)

proc deserialize(self: LootTable, json: JsonValue) {.impl: "loottable_deserialize".} =
  for entry in json["pools"]:
    let pool = LootPool()
    pool.deserialize(entry)
    self.pools.add(pool)
