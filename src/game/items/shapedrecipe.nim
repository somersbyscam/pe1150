import api, recipedefs

proc construct(self: ShapedRecipe, width: int32, height: int32, ingredients: seq[ItemInstance], results: seq[ItemInstance], id: ptr MceUUID) {.impl: "shapedrecipe_construct".} =
  construct(self.itemPack)
  self.id = default(MceUUID)
  self.width = width
  self.height = height
  self.ingredients = ingredients
  self.results = results
  let total = height *% width
  var i = 0'u32
  while i < cast[uint32](total):
    if i < uint32(self.ingredients.len):
      let idx = int(i)
      if self.ingredients[idx].valid and self.ingredients[idx].item != nil and not self.ingredients[idx].isNull():
        self.itemPack.add(self.ingredients[idx].getId(), self.ingredients[idx].getAuxValue(), 1)
    inc i
  if id == nil:
    self.generateUUID()
  else:
    self.id = id[]

proc generateUUID(self: ShapedRecipe) {.impl: "shapedrecipe_generateUUID".} =
  let h = newCryptoHashHash(CryptoHashHashType(0))
  for i in 0 ..< self.ingredients.len:
    var image = hashImage(self.ingredients[i])
    CryptoHashHash_update(h, addr image[0], 0x2c)
  for i in 0 ..< self.results.len:
    var image = hashImage(self.results[i])
    CryptoHashHash_update(h, addr image[0], 0x2c)
  self.id = h.getUUID()

proc setId(self: ShapedRecipe, id: MceUUID) {.impl: "shapedrecipe_setId".} =
  self.id = id

proc construct(self: ShapedRecipe, other: ShapedRecipe) {.impl: "shapedrecipe_constructV2".} =
  construct(Recipe(self), Recipe(other))
  self.width = other.width
  self.height = other.height
  self.ingredients = move(other.ingredients)
  self.results = move(other.results)

proc destruct(self: ShapedRecipe) {.impl: "shapedrecipe_destruct".} =
  self.results = @[]
  self.ingredients = @[]
  Recipe_destruct(self)

proc assemble(self: ShapedRecipe, container: CraftingContainer): ptr seq[ItemInstance] {.impl: "shapedrecipe_assemble".} = addr self.results

proc getCraftingSize(self: ShapedRecipe): int32 {.impl: "shapedrecipe_getCraftingSize".} =
  if self.width < 3 and self.height < 3:
    return 0
  1

proc getIngredient(self: ShapedRecipe, x: int32, y: int32, unused: int32): ptr ItemInstance {.impl: "shapedrecipe_getIngredient".} =
  if (x or y) >= 0 and x < self.width and y < self.height:
    let idx = self.width *% y +% x
    if cast[uint32](idx) < uint32(self.ingredients.len):
      return addr self.ingredients[idx]
  addr ItemInstance.EMPTY_ITEM

proc getResultItem(self: ShapedRecipe): ptr seq[ItemInstance] {.impl: "shapedrecipe_getResultItem".} = addr self.results

proc isShapeless(self: ShapedRecipe): bool {.impl: "shapedrecipe_isShapeless".} = false

proc matches(self: ShapedRecipe, container: CraftingContainer, level: Level): bool {.impl: "shapedrecipe_matches".} =
  if self.width < 4:
    var ox = 0'i32
    while true:
      if self.height < 4:
        var oy = -1'i32
        while true:
          inc oy
          if self.matches(container, ox, oy, true):
            return true
          if self.matches(container, ox, oy, false):
            return true
          if not (oy < 3 - self.height):
            break
      let more = ox < 3 - self.width
      inc ox
      if not more:
        break
  false

proc matches(self: ShapedRecipe, container: CraftingContainer, offsetX: int32, offsetY: int32, mirrored: bool): bool {.impl: "shapedrecipe_matchesV2".} =
  for cx in 0'i32 ..< 3:
    for cy in 0'i32 ..< 3:
      let relX = cx - offsetX
      let relY = cy - offsetY
      var expected = initItemInstance()
      if (relX or relY) >= 0 and relX < self.width and relY < self.height:
        if mirrored:
          discard expected.assign(self.ingredients[self.width - relX - 1 + relY * self.width])
        else:
          discard expected.assign(self.ingredients[relY * self.width + relX])
      let actual = container.getItem(cx, cy)
      let actualSet = actual.valid and actual.item != nil and not actual.isNull()
      let expectedSet = expected.valid and expected.item != nil and not expected.isNull()
      if actualSet or expectedSet:
        if not expected.valid or expected.item == nil:
          if actualSet:
            return false
        elif actualSet != (not expected.isNull()):
          return false
        if expected.item == nil or actual.item != expected.item:
          return false
        let expectedMap = MapItem.getMapId(expected)
        let actualMap = MapItem.getMapId(actual)
        if not (actualMap == expectedMap):
          return false
        if actual.valid and actual.item != nil and not actual.isNull() and expected.getAuxValue() != 0x7fff:
          if expected.getAuxValue() != actual.getAuxValue():
            return false
  true

proc size(self: ShapedRecipe): int32 {.impl: "shapedrecipe_size".} = self.height *% self.width

proc getItems(self: ShapedRecipe): ptr seq[ItemInstance] {.impl: "shapedrecipe_getItems".} = addr self.ingredients

proc getWidth(self: ShapedRecipe): int32 {.impl: "shapedrecipe_getWidth".} = self.width

proc getHeight(self: ShapedRecipe): int32 {.impl: "shapedrecipe_getHeight".} = self.height
