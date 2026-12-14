import api

proc construct(self: RepairItemRecipe, id: ptr MceUUID) {.impl: "repairitemrecipe_construct".} =
  construct(self.itemPack)
  self.results = @[]
  if id == nil:
    self.id = RepairItemRecipe.ID
  else:
    self.id = id[]

proc assemble(self: RepairItemRecipe, container: CraftingContainer): ptr seq[ItemInstance] {.impl: "repairitemrecipe_assemble".} =
  self.results.setLen(0)
  var found: seq[ItemInstance] = @[]
  var i = 0'i32
  while i < container.getContainerSize():
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull():
      found.add(initItemInstance(it))
      if found.len > 1 and (it.item != found[0].item or found[0].count != 1 or it.count != 1 or
          not it.item.canBeDepleted()):
        return addr self.results
    inc i
  if found.len == 2 and found[0].item == found[1].item and found[0].count == 1 and found[1].count == 1 and
      found[0].item.canBeDepleted():
    let item = found[0].item
    let max = int32(cast[int16](uint16(item.getMaxDamage() and 0xffff)))
    let first = int32(cast[int16](uint16(found[0].getDamageValue() and 0xffff)))
    let second = int32(cast[int16](uint16(found[1].getDamageValue() and 0xffff)))
    var damage = ((first - max) - max) + second + (max div -20) + max
    if damage < 0:
      damage = 0
    self.results.add(initItemInstance(item, 1, damage))
  addr self.results

proc getCraftingSize(self: RepairItemRecipe): int32 {.impl: "repairitemrecipe_getCraftingSize".} = 0

proc getIngredient(self: RepairItemRecipe, x: int32, y: int32, unused: int32): ptr ItemInstance {.impl: "repairitemrecipe_getIngredient".} =
  addr ItemInstance.EMPTY_ITEM

proc getResultItem(self: RepairItemRecipe): ptr seq[ItemInstance] {.impl: "repairitemrecipe_getResultItem".} = addr self.results

proc matches(self: RepairItemRecipe, container: CraftingContainer, level: Level): bool {.impl: "repairitemrecipe_matches".} =
  var found: seq[ItemInstance] = @[]
  var i = 0'i32
  while i < container.getContainerSize():
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull():
      found.add(initItemInstance(it))
      if found.len > 1 and (it.item != found[0].item or found[0].count != 1 or it.count != 1 or
          not it.item.canBeDepleted()):
        return false
    inc i
  found.len == 2

proc size(self: RepairItemRecipe): int32 {.impl: "repairitemrecipe_size".} = 4

proc destruct(self: RepairItemRecipe) {.impl: "repairitemrecipe_destruct".} =
  self.results = @[]
  Recipe_destruct(self)
