import api

proc construct(self: MapExtendingRecipe, id: MceUUID) {.impl: "mapextendingrecipe_construct".} =
  construct(self.itemPack)
  self.results = @[]
  self.id = id

proc construct(self: MapExtendingRecipe) {.impl: "mapextendingrecipe_constructV2".} =
  construct(self.itemPack)
  self.results = @[]
  self.id = MapExtendingRecipe.ID

proc matches(self: MapExtendingRecipe, container: CraftingContainer, level: Level): bool {.impl: "mapextendingrecipe_matches".} =
  var map = initItemInstance()
  var papers = 0'i32
  var i = 0'i32
  while i < container.getContainerSize():
    let it = container.getItem(i)
    if not it.valid:
      return false
    if it.item == nil:
      return false
    if it.isNull():
      return false
    if i == 4 and it.item == Item.mFilledMap:
      discard map.assign(it)
    else:
      if it.item != Item.mPaper:
        return false
      papers = papers + 1
    inc i
  if not map.valid:
    return false
  if map.item == nil:
    return false
  if papers < 8 or map.isNull():
    return false
  if cast[int16](uint16(map.getAuxValue() and 0xffff)) < 3:
    let mapId = MapItem.getMapId(map)
    if not level.doesMapExist(mapId):
      return false
    return int32(MapItem.getSavedData(mapId, level).scale) < MapConstants.MAX_SCALE
  false

proc assemble(self: MapExtendingRecipe, container: CraftingContainer): ptr seq[ItemInstance] {.impl: "mapextendingrecipe_assemble".} =
  var map = initItemInstance()
  self.results.setLen(0)
  var i = 0'i32
  while i < container.getContainerSize():
    if map.valid and map.item != nil and not map.isNull():
      break
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull() and it.item == Item.mFilledMap:
      discard map.assign(it)
    inc i
  var copy = initItemInstance(map)
  copy.count = uint8(copy.getMaxStackSize() != 0)
  if not copy.hasUserData():
    copy.setUserData(newCompoundTag())
  copy.getUserData().putBoolean(MapItem.TAG_MAP_SCALING, true)
  self.results.add(initItemInstance(copy))
  addr self.results

proc getResultItem(self: MapExtendingRecipe): ptr seq[ItemInstance] {.impl: "mapextendingrecipe_getResultItem".} = addr self.results

proc getCraftingSize(self: MapExtendingRecipe): int32 {.impl: "mapextendingrecipe_getCraftingSize".} = 1

proc getIngredient(self: MapExtendingRecipe, x: int32, y: int32, unused: int32): ptr ItemInstance {.impl: "mapextendingrecipe_getIngredient".} =
  addr ItemInstance.EMPTY_ITEM

proc size(self: MapExtendingRecipe): int32 {.impl: "mapextendingrecipe_size".} = 9

proc destruct(self: MapExtendingRecipe) {.impl: "mapextendingrecipe_destruct".} =
  self.results = @[]
  Recipe_destruct(self)
