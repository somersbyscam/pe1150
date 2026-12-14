import api, recipedefs

proc addRecipes(T: typedesc[WeaponRecipes], recipes: Recipes) {.impl: "weaponrecipes_addRecipes".} =
  recipes.addShapedRecipe(initItemInstance(Item.mSword_wood), Recipes.Shape("X", "X", "#"), definition('#', Item.mStick, 'X', Block.mWoodPlanks))
  recipes.addShapedRecipe(initItemInstance(Item.mSword_stone), Recipes.Shape("X", "X", "#"), definition('#', Item.mStick, 'X', Block.mCobblestone))
  recipes.addShapedRecipe(initItemInstance(Item.mSword_iron), Recipes.Shape("X", "X", "#"), definition('#', Item.mStick, 'X', Item.mIronIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mSword_diamond), Recipes.Shape("X", "X", "#"), definition('#', Item.mStick, 'X', Item.mDiamond))
  recipes.addShapedRecipe(initItemInstance(Item.mSword_gold), Recipes.Shape("X", "X", "#"), definition('#', Item.mStick, 'X', Item.mGoldIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mBow, 1), " #X", "# X", " #X", definition('X', Item.mString, '#', Item.mStick))
  recipes.addShapedRecipe(initItemInstance(Item.mArrow, 4), "X", "#", "Y", definition('Y', Item.mFeather, 'X', Item.mFlint, '#', Item.mStick))
  var i = 5'i32
  while i < Potion.getPotionCount():
    recipes.addShapedRecipe(initItemInstance(Item.mArrow, 8, i + 1), "XXX", "X#X", "XXX", definition('X', Item.mArrow, '#', initItemInstance(Item.mLingering_potion, 1, i)))
    inc i
