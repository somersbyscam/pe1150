import api

proc construct(self: MapCloningRecipe) {.impl: "mapcloningrecipe_construct".} =
  construct(self.itemPack)
  self.results = @[]
  self.id = MapCloningRecipe.ID

proc construct(self: MapCloningRecipe, id: MceUUID) {.impl: "mapcloningrecipe_constructV2".} =
  construct(self.itemPack)
  self.results = @[]
  self.id = id

proc matches(self: MapCloningRecipe, container: CraftingContainer, level: Level): bool {.impl: "mapcloningrecipe_matches".} =
  var map = initItemInstance()
  var empties = 0'i32
  var i = 0'i32
  while i < container.getContainerSize():
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull():
      if it.item != Item.mFilledMap:
        if it.item != Item.mEmptyMap:
          return false
        empties = empties + 1
        inc i
        continue
      if map.valid and map.item != nil and not map.isNull():
        return false
      discard map.assign(it)
    inc i
  var found = false
  if map.valid and map.item != nil:
    found = not map.isNull()
  empties > 0 and found

proc assemble(self: MapCloningRecipe, container: CraftingContainer): ptr seq[ItemInstance] {.impl: "mapcloningrecipe_assemble".} =
  var map = initItemInstance()
  self.results.setLen(0)
  var empties = 0'i32
  var i = 0'i32
  while i < container.getContainerSize():
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull():
      if it.item == Item.mFilledMap:
        if map.valid and map.item != nil and not map.isNull():
          return addr self.results
        discard map.assign(it)
      else:
        if it.item != Item.mEmptyMap:
          return addr self.results
        empties = empties + 1
    inc i
  if map.valid and map.item != nil:
    if empties > 0 and not map.isNull():
      var copy = initItemInstance(Item.mFilledMap, empties + 1, int32(cast[int16](uint16(map.getAuxValue() and 0xffff))))
      copy.setUserData(map.getUserData().clone())
      self.results.add(initItemInstance(copy))
  addr self.results

proc size(self: MapCloningRecipe): int32 {.impl: "mapcloningrecipe_size".} = 9

proc getResultItem(self: MapCloningRecipe): ptr seq[ItemInstance] {.impl: "mapcloningrecipe_getResultItem".} = addr self.results

proc getCraftingSize(self: MapCloningRecipe): int32 {.impl: "mapcloningrecipe_getCraftingSize".} = 1

proc getIngredient(self: MapCloningRecipe, x: int32, y: int32, unused: int32): ptr ItemInstance {.impl: "mapcloningrecipe_getIngredient".} =
  addr ItemInstance.EMPTY_ITEM

proc destruct(self: MapCloningRecipe) {.impl: "mapcloningrecipe_destruct".} =
  self.results = @[]
  Recipe_destruct(self)
