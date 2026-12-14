import api, recipedefs

proc destruct(self: ShapelessRecipe) {.impl: "shapelessrecipe_destruct".} =
  self.results = @[]
  self.ingredients = @[]
  Recipe_destruct(self)

proc construct(self: ShapelessRecipe, ingredients: seq[ItemInstance], results: seq[ItemInstance], id: ptr MceUUID) {.impl: "shapelessrecipe_construct".} =
  construct(self.itemPack)
  self.id = default(MceUUID)
  self.ingredients = ingredients
  self.results = results
  for i in 0 ..< ingredients.len:
    if not ingredients[i].isNull():
      self.itemPack.add(ingredients[i].getId(), ingredients[i].getAuxValue(), 1)
  var n = uint32(self.ingredients.len)
  var w = 0'u32
  if n < 5:
    w = 2
    if n < 2:
      w = n
    n = (n - 1) shr 1
  else:
    n = (n - 1) div 3
    w = 3
  self.width = cast[int32](w)
  self.height = cast[int32](n + 1)
  if id == nil:
    self.generateUUID()
  else:
    self.id = id[]

proc generateUUID(self: ShapelessRecipe) {.impl: "shapelessrecipe_generateUUID".} =
  let h = newCryptoHashHash(CryptoHashHashType(0))
  for i in 0 ..< self.results.len:
    var image = hashImage(self.results[i])
    CryptoHashHash_update(h, addr image[0], 0x2c)
  for i in 0 ..< self.ingredients.len:
    var image = hashImage(self.ingredients[i])
    CryptoHashHash_update(h, addr image[0], 0x2c)
  self.id = h.getUUID()

proc setId(self: ShapelessRecipe, id: MceUUID) {.impl: "shapelessrecipe_setId".} =
  self.id = id

proc construct(self: ShapelessRecipe, other: ShapelessRecipe) {.impl: "shapelessrecipe_constructV2".} =
  construct(Recipe(self), Recipe(other))

  self.ingredients = copyItems(other.ingredients)
  self.results = copyItems(other.results)

proc assemble(self: ShapelessRecipe, container: CraftingContainer): ptr seq[ItemInstance] {.impl: "shapelessrecipe_assemble".} = addr self.results

proc getCraftingSize(self: ShapelessRecipe): int32 {.impl: "shapelessrecipe_getCraftingSize".} =
  if self.ingredients.len > 4:
    return 1
  0

proc getIngredient(self: ShapelessRecipe, x: int32, y: int32, unused: int32): ptr ItemInstance {.impl: "shapelessrecipe_getIngredient".} =
  if (x or y) >= 0 and x < self.width and y < self.height:
    let idx = self.width *% y +% x
    if cast[uint32](idx) < uint32(self.ingredients.len):
      return addr self.ingredients[idx]
  addr ItemInstance.EMPTY_ITEM

proc getResultItem(self: ShapelessRecipe): ptr seq[ItemInstance] {.impl: "shapelessrecipe_getResultItem".} = addr self.results

proc isShapeless(self: ShapelessRecipe): bool {.impl: "shapelessrecipe_isShapeless".} = true

proc matches(self: ShapelessRecipe, container: CraftingContainer, level: Level): bool {.impl: "shapelessrecipe_matches".} =
  var pending = copyItems(self.ingredients)
  for row in 0'i32 ..< 3:
    for col in 0'i32 ..< 3:
      let actual = container.getItem(col, row)
      if actual.valid and actual.item != nil and not actual.isNull():
        var found = -1
        for i in 0 ..< pending.len:
          if pending[i].item != nil and actual.item == pending[i].item:
            let expectedMap = MapItem.getMapId(pending[i])
            let actualMap = MapItem.getMapId(actual)
            if actualMap == expectedMap:
              if pending[i].getAuxValue() == 0x7fff or actual.getAuxValue() == pending[i].getAuxValue():
                found = i
                break
        if found < 0:
          return false
        pending.delete(found)
  pending.len == 0

proc size(self: ShapelessRecipe): int32 {.impl: "shapelessrecipe_size".} = int32(self.ingredients.len)

proc getIngredients(self: ShapelessRecipe): ptr seq[ItemInstance] {.impl: "shapelessrecipe_getIngredients".} = addr self.ingredients

proc getItems(self: ShapelessRecipe): ptr seq[ItemInstance] {.impl: "shapelessrecipe_getItems".} = addr self.ingredients

proc getWidth(self: ShapelessRecipe): int32 {.impl: "shapelessrecipe_getWidth".} = self.width

proc getHeight(self: ShapelessRecipe): int32 {.impl: "shapelessrecipe_getHeight".} = self.height
