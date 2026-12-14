import api

proc getInstance(T: typedesc[FurnaceRecipes]): ptr FurnaceRecipes {.impl: "furnacerecipes_getInstance".} =
  if FurnaceRecipes.mInstance == nil:
    let created = new(FurnaceRecipes)
    created[].construct()
    FurnaceRecipes.mInstance = created
  addr FurnaceRecipes.mInstance[]

proc isFurnaceItem(self: FurnaceRecipes, inst: ItemInstance): bool {.impl: "furnacerecipes_isFurnaceItem".} =
  if self.recipes.contains(inst.getId()):
    return true
  self.auxRecipes.contains(inst.getIdAux())

proc getResult(self: FurnaceRecipes, inst: ItemInstance): ItemInstance {.impl: "furnacerecipes_getResult".} =
  if not inst.valid or inst.item == nil or inst.isNull():
    return initItemInstance()
  let id = inst.getId()
  if self.recipes.contains(id):
    return initItemInstance(self.recipes.getOrDefault(id))
  let idAux = inst.getIdAux()
  if self.auxRecipes.contains(idAux):
    return initItemInstance(self.auxRecipes.getOrDefault(idAux))
  initItemInstance()

proc addFurnaceRecipe(self: var FurnaceRecipes, itemId: int32, res: ItemInstance) {.impl: "furnacerecipes_addFurnaceRecipe".} =
  discard self.recipes.mgetOrPut(itemId, initItemInstance()).assign(res)

proc addFurnaceRecipeAuxData(self: var FurnaceRecipes, itemId: int16, aux: int16, res: ItemInstance) {.impl: "furnacerecipes_addFurnaceRecipeAuxData".} =
  let key = int32(aux) or (int32(cast[uint16](itemId)) shl 16)
  if not self.auxRecipes.contains(key):
    discard self.auxRecipes.mgetOrPut(key, initItemInstance(res))

proc clearFurnaceRecipes(self: var FurnaceRecipes) {.impl: "furnacerecipes_clearFurnaceRecipes".} =
  self.recipes.clear()
  self.auxRecipes.clear()

proc construct(self: var FurnaceRecipes) {.impl: "furnacerecipes_construct".} =
  self.recipes.clear()
  self.auxRecipes.clear()
  self.init()

proc init(self: var FurnaceRecipes) {.impl: "furnacerecipes_init".} =
  self.recipes.clear()
  self.auxRecipes.clear()
  self.addFurnaceRecipe(int32(Block.mIronOre.blockId.value), initItemInstance(Item.mIronIngot))
  self.addFurnaceRecipe(int32(Block.mGoldOre.blockId.value), initItemInstance(Item.mGoldIngot))
  self.addFurnaceRecipe(int32(Block.mEmeraldOre.blockId.value), initItemInstance(Item.mEmerald))
  self.addFurnaceRecipe(int32(Block.mDiamondOre.blockId.value), initItemInstance(Item.mDiamond))
  self.addFurnaceRecipe(int32(Block.mSand.blockId.value), initItemInstance(Block.mGlass))
  self.addFurnaceRecipe(int32(Item.mPorkChop_raw.id), initItemInstance(Item.mPorkChop_cooked))
  self.addFurnaceRecipe(int32(Item.mBeef_raw.id), initItemInstance(Item.mBeef_cooked))
  self.addFurnaceRecipe(int32(Item.mChicken_raw.id), initItemInstance(Item.mChicken_cooked))
  self.addFurnaceRecipe(int32(Item.mMutton_raw.id), initItemInstance(Item.mMutton_cooked))
  self.addFurnaceRecipe(int32(Item.mRabbitRaw.id), initItemInstance(Item.mRabbitCooked))
  self.addFurnaceRecipe(int32(Item.mFish_raw_cod.id), initItemInstance(Item.mFish_cooked_cod))
  self.addFurnaceRecipe(int32(Item.mFish_raw_salmon.id), initItemInstance(Item.mFish_cooked_salmon))
  self.addFurnaceRecipeAuxData(int16(Block.mStoneBrick.blockId.value), 0, initItemInstance(Block.mStoneBrick, 1, 2))
  self.addFurnaceRecipeAuxData(int16(Block.mSponge.blockId.value), 1, initItemInstance(Block.mSponge, 1, 0))
  self.addFurnaceRecipe(int32(Block.mCobblestone.blockId.value), initItemInstance(Block.mStone))
  self.addFurnaceRecipe(int32(Item.mClay.id), initItemInstance(Item.mBrick))
  self.addFurnaceRecipe(int32(Block.mCactus.blockId.value), initItemInstance(Item.mDye_powder, 1, 2))
  self.addFurnaceRecipe(int32(Block.mLog.blockId.value), initItemInstance(Item.mCoal, 1, 1))
  self.addFurnaceRecipe(int32(Block.mLog2.blockId.value), initItemInstance(Item.mCoal, 1, 1))
  self.addFurnaceRecipe(int32(Block.mNetherrack.blockId.value), initItemInstance(Item.mNetherbrick))
  self.addFurnaceRecipe(int32(Item.mPotato.id), initItemInstance(Item.mPotatoBaked))
  self.addFurnaceRecipe(int32(Block.mClay.blockId.value), initItemInstance(Block.mHardenedClay))
  self.addFurnaceRecipe(int32(Block.mCoalOre.blockId.value), initItemInstance(Item.mCoal))
  self.addFurnaceRecipe(int32(Block.mRedStoneOre.blockId.value), initItemInstance(Item.mRedStone))
  self.addFurnaceRecipe(int32(Block.mLapisOre.blockId.value), initItemInstance(Item.mDye_powder, 1, 4))
  self.addFurnaceRecipe(int32(Block.mQuartzOre.blockId.value), initItemInstance(Item.mNetherQuartz, 1))
  self.addFurnaceRecipe(int32(Item.mChorusFruit.id), initItemInstance(Item.mChorusFruitPopped))
  self.addFurnaceRecipe(int32(Item.mSword_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mPickAxe_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mHatchet_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mShovel_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mHoe_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mHelmet_chain.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mChestplate_chain.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mLeggings_chain.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mBoots_chain.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mHelmet_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mChestplate_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mLeggings_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mBoots_iron.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mIronHorseArmor.id), initItemInstance(Item.mIron_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mSword_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mPickAxe_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mHatchet_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mShovel_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mHoe_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mHelmet_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mChestplate_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mLeggings_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mBoots_gold.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipe(int32(Item.mGoldHorseArmor.id), initItemInstance(Item.mGold_nugget, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 0, initItemInstance(Block.mGlazedTerracottaWhite, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 1, initItemInstance(Block.mGlazedTerracottaOrange, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 2, initItemInstance(Block.mGlazedTerracottaMagenta, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 3, initItemInstance(Block.mGlazedTerracottaLightBlue, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 4, initItemInstance(Block.mGlazedTerracottaYellow, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 5, initItemInstance(Block.mGlazedTerracottaLime, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 6, initItemInstance(Block.mGlazedTerracottaPink, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 7, initItemInstance(Block.mGlazedTerracottaGray, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 8, initItemInstance(Block.mGlazedTerracottaSilver, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 9, initItemInstance(Block.mGlazedTerracottaCyan, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 10, initItemInstance(Block.mGlazedTerracottaPurple, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 11, initItemInstance(Block.mGlazedTerracottaBlue, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 12, initItemInstance(Block.mGlazedTerracottaBrown, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 13, initItemInstance(Block.mGlazedTerracottaGreen, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 14, initItemInstance(Block.mGlazedTerracottaRed, 1))
  self.addFurnaceRecipeAuxData(int16(Block.mStainedClay.blockId.value), 15, initItemInstance(Block.mGlazedTerracottaBlack, 1))

proc init(T: typedesc[FurnaceRecipes]) {.impl: "furnacerecipes_initV2".} =
  FurnaceRecipes.getInstance()[].init()

proc teardownFurnaceRecipes(T: typedesc[FurnaceRecipes]) {.impl: "furnacerecipes_teardownFurnaceRecipes".} =
  FurnaceRecipes.mInstance = nil
