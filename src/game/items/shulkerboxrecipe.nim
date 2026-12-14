import api

proc construct(self: ShulkerBoxRecipe, ingredients: seq[ItemInstance], results: seq[ItemInstance], id: ptr MceUUID) {.impl: "shulkerboxrecipe_construct".} =
  construct(ShapelessRecipe(self), ingredients, results, id)
  self.shulkerResults = @[]
  self.id = ShulkerBoxRecipe.ID

proc assemble(self: ShulkerBoxRecipe, container: CraftingContainer): ptr seq[ItemInstance] {.impl: "shulkerboxrecipe_assemble".} =
  self.shulkerResults.setLen(0)
  var res = initItemInstance(self.getResultItem()[][0])
  var i = 0'i32
  while i < container.getContainerSize():
    let it = container.getItem(i)
    if it.valid and it.item != nil and not it.isNull() and it.blockObj == Block.mShulkerBox:
      if it.hasUserData():
        res.setUserData(it.getUserData().clone())
    inc i
  self.shulkerResults.add(initItemInstance(res))
  addr self.shulkerResults

proc destruct(self: ShulkerBoxRecipe) {.impl: "shulkerboxrecipe_destruct".} =
  self.shulkerResults = @[]
  ShapelessRecipe_destruct(self)
