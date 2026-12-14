import api, recipedefs

proc addRecipes(T: typedesc[ArmorRecipes], recipes: Recipes) {.impl: "armorrecipes_addRecipes".} =
  recipes.addShapedRecipe(initItemInstance(Item.mHelmet_leather), Recipes.Shape("XXX", "X X"), definition('X', Item.mLeather))
  recipes.addShapedRecipe(initItemInstance(Item.mChestplate_leather), Recipes.Shape("X X", "XXX", "XXX"), definition('X', Item.mLeather))
  recipes.addShapedRecipe(initItemInstance(Item.mLeggings_leather), Recipes.Shape("XXX", "X X", "X X"), definition('X', Item.mLeather))
  recipes.addShapedRecipe(initItemInstance(Item.mBoots_leather), Recipes.Shape("X X", "X X"), definition('X', Item.mLeather))
  recipes.addShapedRecipe(initItemInstance(Item.mHelmet_iron), Recipes.Shape("XXX", "X X"), definition('X', Item.mIronIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mChestplate_iron), Recipes.Shape("X X", "XXX", "XXX"), definition('X', Item.mIronIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mLeggings_iron), Recipes.Shape("XXX", "X X", "X X"), definition('X', Item.mIronIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mBoots_iron), Recipes.Shape("X X", "X X"), definition('X', Item.mIronIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mHelmet_diamond), Recipes.Shape("XXX", "X X"), definition('X', Item.mDiamond))
  recipes.addShapedRecipe(initItemInstance(Item.mChestplate_diamond), Recipes.Shape("X X", "XXX", "XXX"), definition('X', Item.mDiamond))
  recipes.addShapedRecipe(initItemInstance(Item.mLeggings_diamond), Recipes.Shape("XXX", "X X", "X X"), definition('X', Item.mDiamond))
  recipes.addShapedRecipe(initItemInstance(Item.mBoots_diamond), Recipes.Shape("X X", "X X"), definition('X', Item.mDiamond))
  recipes.addShapedRecipe(initItemInstance(Item.mHelmet_gold), Recipes.Shape("XXX", "X X"), definition('X', Item.mGoldIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mChestplate_gold), Recipes.Shape("X X", "XXX", "XXX"), definition('X', Item.mGoldIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mLeggings_gold), Recipes.Shape("XXX", "X X", "X X"), definition('X', Item.mGoldIngot))
  recipes.addShapedRecipe(initItemInstance(Item.mBoots_gold), Recipes.Shape("X X", "X X"), definition('X', Item.mGoldIngot))
