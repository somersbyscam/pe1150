import api, recipedefs

proc addRecipes(T: typedesc[FoodRecipes], recipes: Recipes) {.impl: "foodrecipes_addRecipes".} =
  recipes.addShapelessRecipe(initItemInstance(Item.mMushroomStew), definition('\0', Block.mBrownMushroom, '\0', Block.mRedMushroom, '\0', Item.mBowl))
  recipes.addShapedRecipe(initItemInstance(Item.mBeetrootSoup), "BBB", "BBB", " # ", definition('B', Item.mBeetroot, '#', Item.mBowl))
  recipes.addShapedRecipe(initItemInstance(Item.mCookie, 8), "#X#", definition('X', initItemInstance(Item.mDye_powder, 1, 3), '#', Item.mWheat))
  recipes.addShapedRecipe(initItemInstance(Block.mMelon), "MMM", "MMM", "MMM", definition('M', Item.mMelonSlice))
  recipes.addShapedRecipe(initItemInstance(Item.mMelonSlice, 9), "#", definition('#', Block.mMelon))
  recipes.addShapedRecipe(initItemInstance(Item.mSeeds_melon), "M", definition('M', Item.mMelonSlice))
  recipes.addShapedRecipe(initItemInstance(Item.mSeeds_pumpkin, 4), "M", definition('M', Block.mPumpkin))
  recipes.addShapelessRecipe(initItemInstance(Item.mPumpkinPie), definition('\0', Block.mPumpkin, '\0', Item.mSugar, '\0', Item.mEgg))
  recipes.addShapedRecipe(initItemInstance(Item.mFermented_spider_eye), "RB", " #", definition('R', Item.mSpider_eye, 'B', Item.mSugar, '#', Block.mBrownMushroom))
