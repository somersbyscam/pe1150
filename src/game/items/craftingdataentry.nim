import api
import net/packets/serialize

proc writeItems(stream: BinaryStream, items: seq[ItemInstance]) =
  stream.writeUnsignedVarInt(uint32(items.len))
  for it in items:
    stream.writeItem(it)

proc readItems(stream: ReadOnlyBinaryStream): seq[ItemInstance] =
  var n = stream.getListCount()
  if listFits(n, 0x2c):
    while n != 0:
      result.add stream.getItem()
      dec n
  else:
    stream.skipToEnd()

proc writeShaped(stream: BinaryStream, recipe: ShapedRecipe) =
  stream.writeVarInt(recipe.getWidth())
  stream.writeVarInt(recipe.getHeight())
  let size = recipe.getCraftingSize()
  var y = 0'i32
  while y < recipe.getHeight():
    var x = 0'i32
    while x < recipe.getWidth():
      stream.writeItem(recipe.getIngredient(x, y, size)[])
      inc x
    inc y
  writeItems(stream, recipe.getResultItem()[])
  stream.writeUuid(recipe.getId())

proc readShaped(stream: ReadOnlyBinaryStream): ShapedRecipe =
  let width = stream.getVarInt()
  let height = stream.getVarInt()
  var total = cast[int32](cast[uint32](height) * cast[uint32](width))
  # every ingredient takes at least one byte
  if cast[uint32](total) > stream.bytesLeft(): total = 0
  var ingredients: seq[ItemInstance] = @[]
  if total != 0:
    for i in 0 ..< int(cast[uint32](total)):
      ingredients.add(initItemInstance())
    for i in 0 ..< int(total):
      ingredients[i] = stream.getItem()
  let results = readItems(stream)
  var id = stream.getUuid()
  newShapedRecipe(width, height, ingredients, results, addr id)

proc writeShapeless(stream: BinaryStream, recipe: ShapelessRecipe) =
  writeItems(stream, recipe.getIngredients()[])
  writeItems(stream, recipe.getResultItem()[])
  stream.writeUuid(recipe.getId())

proc readShapeless(stream: ReadOnlyBinaryStream): (seq[ItemInstance], seq[ItemInstance], MceUUID) =
  let ingredients = readItems(stream)
  let results = readItems(stream)
  (ingredients, results, stream.getUuid())

proc write(self: CraftingDataEntry, stream: BinaryStream) {.impl: "craftingdataentry_write".} =
  stream.writeVarInt(self.entryType)
  case self.entryType
  of 0: writeShapeless(stream, ShapelessRecipe(self.recipe))
  of 1: writeShaped(stream, ShapedRecipe(self.recipe))
  of 2:
    stream.writeVarInt(self.itemId)
    stream.writeItem(self.result)
  of 3:
    stream.writeVarInt(self.itemId)
    stream.writeVarInt(self.itemAux)
    stream.writeItem(self.result)
  of 4: stream.writeUuid(self.recipe.getId())
  of 5: writeShapeless(stream, ShapelessRecipe(self.recipe))
  else: discard

proc read(self: var CraftingDataEntry, stream: ReadOnlyBinaryStream) {.impl: "craftingdataentry_read".} =
  self.entryType = stream.getVarInt()
  case self.entryType
  of 0:
    let (ingredients, results, id) = readShapeless(stream)
    var uuid = id
    self.recipe = newShapelessRecipe(ingredients, results, addr uuid)
  of 1:
    self.recipe = readShaped(stream)
  of 2:
    self.itemId = stream.getVarInt()
    self.result = stream.getItem()
  of 3:
    self.itemId = stream.getVarInt()
    self.itemAux = stream.getVarInt()
    self.result = stream.getItem()
  of 4:
    var id = stream.getUuid()
    if RepairItemRecipe.ID == id:
      self.recipe = newRepairItemRecipe(addr id)
    elif MapExtendingRecipe.ID == id:
      self.recipe = newMapExtendingRecipe(id)
    elif MapCloningRecipe.ID == id:
      self.recipe = newMapCloningRecipe(id)
    elif MapUpgradingRecipe.ID == id:
      self.recipe = newMapUpgradingRecipe(id)
  of 5:
    let (ingredients, results, id) = readShapeless(stream)
    var uuid = id
    self.recipe = newShulkerBoxRecipe(ingredients, results, addr uuid)
  else: discard

proc fillFromFurnaceRecipe(self: var CraftingDataEntry, itemId: int32, res: ItemInstance) {.impl: "craftingdataentry_fillFromFurnaceRecipe".} =
  self.entryType = 2
  self.itemId = itemId
  discard self.result.assign(res)

proc addFurnaceRecipe(self: CraftingDataEntry, recipes: var FurnaceRecipes) {.impl: "craftingdataentry_addFurnaceRecipe".} =
  recipes.addFurnaceRecipe(self.itemId, self.result)

proc fillFromFurnaceAuxRecipe(self: var CraftingDataEntry, idAux: int32, res: ItemInstance) {.impl: "craftingdataentry_fillFromFurnaceAuxRecipe".} =
  self.entryType = 3
  self.itemId = ashr(idAux, 16)
  self.itemAux = idAux and 0xffff
  discard self.result.assign(res)

proc addFurnaceAuxRecipe(self: CraftingDataEntry, recipes: var FurnaceRecipes) {.impl: "craftingdataentry_addFurnaceAuxRecipe".} =
  recipes.addFurnaceRecipeAuxData(cast[int16](uint16(self.itemId and 0xffff)), cast[int16](uint16(self.itemAux and 0xffff)), self.result)

proc fillFromRecipe(self: var CraftingDataEntry, recipe: Recipe) {.impl: "craftingdataentry_fillFromRecipe".} =
  if recipe.isMultiRecipe():
    self.fillFromMultiRecipe(MultiRecipe(recipe))
    return
  var id = recipe.getId()
  if not recipe.isShapeless():
    self.entryType = 1
    let shaped = ShapedRecipe(recipe)
    self.recipe = newShapedRecipe(shaped.getWidth(), shaped.getHeight(), shaped.getItems()[], recipe.getResultItem()[], addr id)
  elif id == ShulkerBoxRecipe.ID:
    self.entryType = 5
    self.recipe = newShulkerBoxRecipe(ShapelessRecipe(recipe).getItems()[], recipe.getResultItem()[], addr id)
  else:
    self.entryType = 0
    self.recipe = newShapelessRecipe(ShapelessRecipe(recipe).getItems()[], recipe.getResultItem()[], addr id)

proc fillFromMultiRecipe(self: var CraftingDataEntry, recipe: MultiRecipe) {.impl: "craftingdataentry_fillFromMultiRecipe".} =
  self.entryType = 4
  var id = recipe.getId()
  if id == RepairItemRecipe.ID:
    self.recipe = newRepairItemRecipe(addr id)
  elif id == MapExtendingRecipe.ID:
    self.recipe = newMapExtendingRecipe(id)
  elif id == MapCloningRecipe.ID:
    self.recipe = newMapCloningRecipe(id)
  elif id == MapUpgradingRecipe.ID:
    self.recipe = newMapUpgradingRecipe(id)

proc addShapedRecipe(self: CraftingDataEntry, recipes: Recipes) {.impl: "craftingdataentry_addShapedRecipe".} =
  let shaped = ShapedRecipe(self.recipe)
  var id = shaped.getId()
  recipes.addDirectShapedRecipe(newShapedRecipe(shaped.getWidth(), shaped.getHeight(), shaped.getItems()[], shaped.getResultItem()[], addr id))

proc addShapelessRecipe(self: CraftingDataEntry, recipes: Recipes) {.impl: "craftingdataentry_addShapelessRecipe".} =
  let shapeless = ShapelessRecipe(self.recipe)
  var id = shapeless.getId()
  recipes.addDirectShapelessRecipe(newShapelessRecipe(shapeless.getItems()[], shapeless.getResultItem()[], addr id))

proc addShulkerBoxRecipe(self: CraftingDataEntry, recipes: Recipes) {.impl: "craftingdataentry_addShulkerBoxRecipe".} =
  let shapeless = ShapelessRecipe(self.recipe)
  var id = shapeless.getId()
  recipes.addDirectShapelessRecipe(newShulkerBoxRecipe(shapeless.getItems()[], shapeless.getResultItem()[], addr id))

proc addMultiRecipe(self: CraftingDataEntry, recipes: Recipes) {.impl: "craftingdataentry_addMultiRecipe".} =
  var id = self.recipe.getId()
  if id == RepairItemRecipe.ID:
    recipes.addRepairItemRecipe(newRepairItemRecipe(addr id))
  elif id == MapExtendingRecipe.ID:
    recipes.addMultiRecipe(newMapExtendingRecipe(id))
  elif id == MapCloningRecipe.ID:
    recipes.addMultiRecipe(newMapCloningRecipe(id))
  elif id == MapUpgradingRecipe.ID:
    recipes.addMultiRecipe(newMapUpgradingRecipe(id))
