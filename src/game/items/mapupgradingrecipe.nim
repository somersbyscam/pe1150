import api

proc construct(self: MapUpgradingRecipe) {.impl: "mapupgradingrecipe_construct".} =
  construct(self.itemPack)
  self.results = @[]
  self.id = MapUpgradingRecipe.ID

proc construct(self: MapUpgradingRecipe, id: MceUUID) {.impl: "mapupgradingrecipe_constructV2".} =
  construct(self.itemPack)
  self.results = @[]
  self.id = id

proc matches(self: MapUpgradingRecipe, container: CraftingContainer, level: Level): bool {.impl: "mapupgradingrecipe_matches".} =
  var map = initItemInstance()
  var compass = initItemInstance()
  var i = 0'i32
  while i < container.getContainerSize():
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull():
      block decide:
        if it.item == Item.mFilledMap:
          if not (map.valid and map.item != nil and not map.isNull()):
            discard map.assign(it)
            break decide
        if it.item == Item.mCompass:
          if not (compass.valid and compass.item != nil and not compass.isNull()):
            discard compass.assign(it)
            break decide
        if it.item != nil:
          return false
        if it.blockObj != nil:
          return false
    inc i
  if map.valid and map.item != nil:
    if not map.isNull() and compass.valid and compass.item != nil:
      if not compass.isNull():
        if level.doesMapExist(MapItem.getMapId(map)):
          return not MapItem.doesDisplayPlayerMarkers(map)
  false

proc assemble(self: MapUpgradingRecipe, container: CraftingContainer): ptr seq[ItemInstance] {.impl: "mapupgradingrecipe_assemble".} =
  var map = initItemInstance()
  self.results.setLen(0)
  var i = 0'i32
  while i < container.getContainerSize():
    if map.valid and map.item != nil and not map.isNull():
      break
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull() and it.item == Item.mFilledMap:
      discard map.assign(it)
      break
    inc i
  var copy = initItemInstance(map)
  copy.count = uint8(copy.getMaxStackSize() != 0)
  EmptyMapItem.addPlayerMarker(copy)
  self.results.add(initItemInstance(copy))
  addr self.results

proc getResultItem(self: MapUpgradingRecipe): ptr seq[ItemInstance] {.impl: "mapupgradingrecipe_getResultItem".} = addr self.results

proc getCraftingSize(self: MapUpgradingRecipe): int32 {.impl: "mapupgradingrecipe_getCraftingSize".} = 0

proc getIngredient(self: MapUpgradingRecipe, x: int32, y: int32, unused: int32): ptr ItemInstance {.impl: "mapupgradingrecipe_getIngredient".} =
  addr ItemInstance.EMPTY_ITEM

proc size(self: MapUpgradingRecipe): int32 {.impl: "mapupgradingrecipe_size".} = 9

proc destruct(self: MapUpgradingRecipe) {.impl: "mapupgradingrecipe_destruct".} =
  self.results = @[]
  Recipe_destruct(self)
