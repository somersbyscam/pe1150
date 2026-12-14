import api

proc construct(self: var ItemPack) {.impl: "itempack_construct".} =
  self.items = initHashMap[ItemPackIdAux, int32]()

proc construct(self: var ItemPack, other: var ItemPack) {.impl: "itempack_constructV2".} =
  self.items = move(other.items)
  other.items = initHashMap[ItemPackIdAux, int32]()

proc add(self: var ItemPack, id: int32, aux: int32, count: int32) {.impl: "itempack_add".} =
  let key = ItemPackIdAux(id: id, aux: aux)
  let found = self.items.getPtr(key)
  if found != nil:
    found[] = found[] +% count
  else:
    self.items[key] = count

proc remove(self: var ItemPack, id: int32, aux: int32, count: int32): bool {.impl: "itempack_remove".} =
  let key = ItemPackIdAux(id: id, aux: aux)
  let found = self.items.getPtr(key)
  if found == nil:
    return false
  let left = found[] -% count
  found[] = left
  if 0 < left:
    return -1 < left
  discard self.items.del(key)
  -1 < left

proc getItemInstances(self: ItemPack): seq[ItemInstance] {.impl: "itempack_getItemInstances".} =
  for key, count in self.items.pairs:
    result.add(initItemInstance(key.id, count, key.aux))

proc getRecipeItemInstance(T: typedesc[ItemPack], inst: ItemInstance): ItemInstance {.impl: "itempack_getRecipeItemInstance".} =
  construct(result, inst)
  if Recipe.isAnyAuxValue(inst) or inst.isDamageableItem():
    result.setAuxValue(0x7fff)

proc getCount(self: ItemPack, id: int32, aux: int32): int32 {.impl: "itempack_getCount".} =
  self.items.getOrDefault(ItemPackIdAux(id: id, aux: aux))

proc `==`(self: ItemPackIdAux, other: ItemPackIdAux): bool {.impl: "itempack_operator".} =
  if self.id == other.id:
    return self.aux == other.aux
  false
