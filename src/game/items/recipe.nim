import api

proc construct(self: Recipe, other: Recipe) {.impl: "recipe_construct".} =
  construct(self.itemPack, other.itemPack)
  self.id = other.id

proc destruct(self: Recipe) {.impl: "recipe_destruct".} =
  self.itemPack.items.clear()

proc getId(self: Recipe): MceUUID {.impl: "recipe_getId".} = self.id

proc getItemPack(self: Recipe): ptr ItemPack {.impl: "recipe_getItemPack".} = addr self.itemPack

proc isMultiRecipe(self: Recipe): bool {.impl: "recipe_isMultiRecipe".} = false

proc isAnyAuxValue(T: typedesc[Recipe], inst: ItemInstance): bool {.impl: "recipe_isAnyAuxValue".} =
  Recipe.isAnyAuxValue(inst.getId())

proc isAnyAuxValue(T: typedesc[Recipe], id: int32): bool {.impl: "recipe_isAnyAuxValueV2".} =
  if id >= 0x100:
    return false
  for blk in [Block.mWool, Block.mStoneSlab, Block.mStoneSlab2, Block.mSandStone,
      Block.mRedSandstone, Block.mLog, Block.mLog2, Block.mSand,
      Block.mWoodPlanks, Block.mDoublePlant, Block.mRedFlower, Block.mStone]:
    if int32(blk.blockId.value) == id:
      return false
  true

proc countQuantityOfIngredient(self: Recipe, inst: ItemInstance): int32 {.impl: "recipe_countQuantityOfIngredient".} =
  for y in 0'i32 ..< 3:
    for x in 0'i32 ..< 3:
      let p = self.getIngredient(x, y, 3)
      if not p[].isNull() and p[].sameItemAndAux(inst):
        result += int32(p.count)
