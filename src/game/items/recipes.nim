import api, recipedefs

proc construct(self: Recipes) {.impl: "recipes_construct".} =
  self.recipes = @[]
  self.init()

proc init(self: Recipes) {.impl: "recipes_init".} =
  self.clearRecipes()
  ToolRecipes.addRecipes(self)
  WeaponRecipes.addRecipes(self)
  OreRecipes.addRecipes(self)
  FoodRecipes.addRecipes(self)
  StructureRecipes.addRecipes(self)
  ArmorRecipes.addRecipes(self)
  ClothDyeRecipes.addRecipes(self)
  self.addMapRecipes()
  self.addRepairItemRecipe(newRepairItemRecipe(nil))
  self.addShapedRecipe(initItemInstance(Item.mPaper, 3), "###", definition('#', Item.mReeds))
  self.addShapelessRecipe(initItemInstance(Item.mBook, 1), definition('\0', Item.mPaper, '\0', Item.mPaper, '\0', Item.mPaper, '\0', Item.mLeather))
  self.addShapedRecipe(initItemInstance(Block.mCobblestoneWall, 6, 0), "###", "###", definition('#', Block.mCobblestone))
  self.addShapedRecipe(initItemInstance(Block.mCobblestoneWall, 6, 1), "###", "###", definition('#', Block.mMossyCobblestone))
  self.addShapedRecipe(initItemInstance(Block.mNetherFence, 6), "###", "###", definition('#', Block.mNetherBrick))
  self.addFenceRecipes()
  self.addGateRecipes()
  self.addShapedRecipe(initItemInstance(Block.mAnvil, 1, 0), "###", " X ", "XXX", definition('#', Block.mIronBlock, 'X', Item.mIronIngot))
  self.addShapedRecipe(initItemInstance(Block.mBookshelf, 1), "###", "XXX", "###", definition('#', Block.mWoodPlanks, 'X', Item.mBook))
  self.addShapedRecipe(initItemInstance(Block.mSnow, 1), "##", "##", definition('#', Item.mSnowBall))
  self.addShapedRecipe(initItemInstance(Block.mTopSnow, 6), "###", definition('#', Block.mSnow))
  self.addShapedRecipe(initItemInstance(Block.mClay, 1), "##", "##", definition('#', Item.mClay))
  self.addShapedRecipe(initItemInstance(Block.mBrick, 1), "##", "##", definition('#', Item.mBrick))
  self.addShapedRecipe(initItemInstance(Block.mGlowStone, 1), "##", "##", definition('#', Item.mYellowDust))
  self.addShapedRecipe(initItemInstance(Block.mWool, 1), "##", "##", definition('#', Item.mString))
  self.addShapedRecipe(initItemInstance(Block.mTNT, 1), "X#X", "#X#", "X#X", definition('X', Item.mSulphur, '#', Block.mSand))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab, 6, 3), "###", definition('#', Block.mCobblestone))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab, 6, 0), "###", definition('#', Block.mStone))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab, 6, 1), "###", definition('#', Block.mSandStone))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab2, 6, 0), "###", definition('#', Block.mRedSandstone))
  self.addShapedRecipe(initItemInstance(Block.mWoodenSlab, 6, 0), "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mWoodenSlab, 6, 1), "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 1)))
  self.addShapedRecipe(initItemInstance(Block.mWoodenSlab, 6, 2), "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 2)))
  self.addShapedRecipe(initItemInstance(Block.mWoodenSlab, 6, 3), "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 3)))
  self.addShapedRecipe(initItemInstance(Block.mWoodenSlab, 6, 4), "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 4)))
  self.addShapedRecipe(initItemInstance(Block.mWoodenSlab, 6, 5), "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 5)))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab, 6, 4), "###", definition('#', Block.mBrick))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab, 6, 5), "###", definition('#', Block.mStoneBrick))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab, 6, 7), "###", definition('#', Block.mNetherBrick))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab, 6, 6), "###", definition('#', Block.mQuartzBlock))
  self.addShapedRecipe(initItemInstance(Block.mStoneSlab2, 6, 1), "###", definition('#', Block.mPurpurBlock))
  self.addShapedRecipe(initItemInstance(Block.mPurpurBlock, 4), "##", "##", definition('#', Item.mChorusFruitPopped))
  self.addShapedRecipe(initItemInstance(Block.mEndRod, 4), "B", "#", definition('B', Item.mBlazeRod, '#', Item.mChorusFruitPopped))
  self.addShapedRecipe(initItemInstance(Block.mEndBrick, 4), "##", "##", definition('#', Block.mEndStone))
  self.addShapedRecipe(initItemInstance(Block.mLadder, 3), "# #", "###", "# #", definition('#', Item.mStick))
  self.addWoodDoorRecipes()
  self.addShapedRecipe(initItemInstance(Block.mTrapdoor, 2), "###", "###", definition('#', Block.mWoodPlanks))
  self.addShapedRecipe(initItemInstance(Block.mIronTrapdoor, 1), "##", "##", definition('#', Item.mIronIngot))
  self.addShapedRecipe(initItemInstance(Block.mTripwireHook, 2), "I", "S", "W", definition('I', Item.mIronIngot, 'S', Item.mStick, 'W', Block.mWoodPlanks))
  self.addShapedRecipe(initItemInstance(Block.mNote, 1), "WWW", "WRW", "WWW", definition('R', Item.mRedStone, 'W', Block.mWoodPlanks))
  self.addShapedRecipe(initItemInstance(Item.mDoor_iron, 3), "##", "##", "##", definition('#', Item.mIronIngot))
  self.addShapedRecipe(initItemInstance(Item.mSign, 3), "###", "###", " X ", definition('#', Block.mWoodPlanks, 'X', Item.mStick))
  self.addShapedRecipe(@[initItemInstance(Item.mCake, 1, 0), initItemInstance(Item.mBucket, 3, 0)], Recipes.Shape("AAA", "BEB", "CCC"), definition('A', initItemInstance(Item.mBucket, 1, BucketItem.BUCKET_MILK), 'B', Item.mSugar, 'C', Item.mWheat, 'E', Item.mEgg))
  self.addShapedRecipe(initItemInstance(Item.mSugar, 1), "#", definition('#', Item.mReeds))
  self.addShapedRecipe(initItemInstance(Item.mGoldenCarrot, 1), "###", "#X#", "###", definition('#', Item.mGold_nugget, 'X', Item.mCarrot))
  self.addShapedRecipe(initItemInstance(Item.mSpeckled_melon, 1), "###", "#X#", "###", definition('#', Item.mGold_nugget, 'X', Item.mMelonSlice))
  self.addShapedRecipe(initItemInstance(Item.mBlazePowder, 2), @["#"], definition('#', Item.mBlazeRod))
  self.addShapelessRecipe(initItemInstance(Item.mMagma_cream), definition('\0', Item.mBlazePowder, '\0', Item.mSlimeBall))
  self.addShapelessRecipe(initItemInstance(Item.mFermented_spider_eye), definition('\0', Block.mBrownMushroom, '\0', Item.mSugar, '\0', Item.mSpider_eye))
  self.addShapedRecipe(initItemInstance(Block.mWoodPlanks, 4, 0), @["#"], definition('#', initItemInstance(Block.mLog, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mWoodPlanks, 4, 1), @["#"], definition('#', initItemInstance(Block.mLog, 1, 1)))
  self.addShapedRecipe(initItemInstance(Block.mWoodPlanks, 4, 2), @["#"], definition('#', initItemInstance(Block.mLog, 1, 2)))
  self.addShapedRecipe(initItemInstance(Block.mWoodPlanks, 4, 3), @["#"], definition('#', initItemInstance(Block.mLog, 1, 3)))
  self.addShapedRecipe(initItemInstance(Block.mWoodPlanks, 4, 4), @["#"], definition('#', initItemInstance(Block.mLog2, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mWoodPlanks, 4, 5), @["#"], definition('#', initItemInstance(Block.mLog2, 1, 1)))
  self.addShapedRecipe(initItemInstance(Item.mStick, 4), "#", "#", definition('#', Block.mWoodPlanks))
  self.addShapedRecipe(initItemInstance(Block.mTorch, 4), "X", "#", definition('X', Item.mCoal, '#', Item.mStick))
  self.addShapedRecipe(initItemInstance(Block.mTorch, 4), "X", "#", definition('X', initItemInstance(Item.mCoal, 1, 1), '#', Item.mStick))
  self.addShapedRecipe(initItemInstance(Item.mBowl, 4), "# #", " # ", definition('#', Block.mWoodPlanks))
  self.addShapedRecipe(initItemInstance(Item.mRabbitStew, 1), " R ", "CPM", " B ", definition('R', Item.mRabbitCooked, 'C', Item.mCarrot, 'P', Item.mPotatoBaked, 'M', Block.mBrownMushroom, 'B', Item.mBowl))
  self.addShapedRecipe(initItemInstance(Item.mRabbitStew, 1), " R ", "CPM", " B ", definition('R', Item.mRabbitCooked, 'C', Item.mCarrot, 'P', Item.mPotatoBaked, 'M', Block.mRedMushroom, 'B', Item.mBowl))
  self.addShapedRecipe(initItemInstance(Item.mGlass_bottle, 3), "# #", " # ", definition('#', Block.mGlass))
  self.addShapedRecipe(initItemInstance(Item.mFlowerPot, 1), "# #", " # ", definition('#', Item.mBrick))
  self.addShapedRecipe(initItemInstance(Block.mRail, 16), "X X", "X#X", "X X", definition('X', Item.mIronIngot, '#', Item.mStick))
  self.addShapedRecipe(initItemInstance(Block.mGoldenRail, 6), "X X", "X#X", "XRX", definition('X', Item.mGoldIngot, 'R', Item.mRedStone, '#', Item.mStick))
  self.addShapedRecipe(initItemInstance(Block.mDetectorRail, 6), "X X", "X#X", "XRX", definition('X', Item.mIronIngot, 'R', Item.mRedStone, '#', Block.mStonePressurePlate))
  self.addShapedRecipe(initItemInstance(Block.mActivatorRail, 6), "XSX", "XRX", "XSX", definition('X', Item.mIronIngot, 'R', Block.mLitRedStoneTorch, 'S', Item.mStick))
  self.addShapedRecipe(initItemInstance(Item.mMinecart, 1), "# #", "###", definition('#', Item.mIronIngot))
  self.addShapedRecipe(initItemInstance(Item.mChestMinecart, 1), "C", "M", definition('C', Block.mChest, 'M', Item.mMinecart))
  self.addShapedRecipe(initItemInstance(Item.mHopperMinecart, 1), "H", "M", definition('H', Item.mHopper, 'M', Item.mMinecart))
  self.addShapedRecipe(initItemInstance(Item.mCauldron, 1), "# #", "# #", "###", definition('#', Item.mIronIngot))
  self.addShapedRecipe(initItemInstance(Item.mBrewing_stand, 1), " B ", "###", definition('#', Block.mCobblestone, 'B', Item.mBlazeRod))
  self.addShapedRecipe(initItemInstance(Block.mLitPumpkin, 1), "A", "B", definition('A', Block.mPumpkin, 'B', Block.mTorch))
  self.addShapedRecipe(initItemInstance(Item.mBoat, 1, 0), "#P#", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 0), 'P', initItemInstance(Item.mShovel_wood, 1, 0x7fff)))
  self.addShapedRecipe(initItemInstance(Item.mBoat, 1, 1), "#P#", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 1), 'P', initItemInstance(Item.mShovel_wood, 1, 0x7fff)))
  self.addShapedRecipe(initItemInstance(Item.mBoat, 1, 2), "#P#", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 2), 'P', initItemInstance(Item.mShovel_wood, 1, 0x7fff)))
  self.addShapedRecipe(initItemInstance(Item.mBoat, 1, 3), "#P#", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 3), 'P', initItemInstance(Item.mShovel_wood, 1, 0x7fff)))
  self.addShapedRecipe(initItemInstance(Item.mBoat, 1, 4), "#P#", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 4), 'P', initItemInstance(Item.mShovel_wood, 1, 0x7fff)))
  self.addShapedRecipe(initItemInstance(Item.mBoat, 1, 5), "#P#", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 5), 'P', initItemInstance(Item.mShovel_wood, 1, 0x7fff)))
  self.addShapedRecipe(initItemInstance(Item.mBucket, 1, 0), "# #", " # ", definition('#', Item.mIronIngot))
  self.addShapelessRecipe(initItemInstance(Item.mFlintAndSteel, 1), definition('\0', Item.mIronIngot, '\0', Item.mFlint))
  self.addShapedRecipe(initItemInstance(Item.mBread, 1), "###", definition('#', Item.mWheat))
  self.addWoodStairsRecipes()
  self.addStoneStairsRecipes()
  self.addShapedRecipe(initItemInstance(Item.mFishingRod, 1), "  #", " #X", "# X", definition('#', Item.mStick, 'X', Item.mString))
  self.addShapedRecipe(initItemInstance(Item.mCarrotOnAStick, 1), "# ", " X", definition('#', Item.mFishingRod, 'X', Item.mCarrot))
  self.addShapedRecipe(initItemInstance(Item.mPainting, 1), "###", "#X#", "###", definition('#', Item.mStick, 'X', Block.mWool))
  self.addShapedRecipe(initItemInstance(Item.mApple_gold, 1, 0), "###", "#X#", "###", definition('#', Item.mGoldIngot, 'X', Item.mApple))
  self.addShapedRecipe(initItemInstance(Item.mApple_enchanted, 1, 1), "###", "#X#", "###", definition('#', Block.mGoldBlock, 'X', Item.mApple))
  self.addShapedRecipe(initItemInstance(Block.mLever, 1), "X", "#", definition('#', Block.mCobblestone, 'X', Item.mStick))
  self.addShapedRecipe(initItemInstance(Block.mLitRedStoneTorch, 1), "X", "#", definition('#', Item.mStick, 'X', Item.mRedStone))
  self.addShapedRecipe(initItemInstance(Block.mDaylightDetector, 1), "GGG", "QQQ", "WWW", definition('G', Block.mGlass, 'Q', Item.mNetherQuartz, 'W', Block.mWoodenSlab))
  self.addShapedRecipe(initItemInstance(Item.mRepeater, 1), "#X#", "III", definition('#', Block.mLitRedStoneTorch, 'X', Item.mRedStone, 'I', Block.mStone))
  self.addShapedRecipe(initItemInstance(Block.mUnlitRedStoneLamp, 1), " X ", "X#X", " X ", definition('X', Item.mRedStone, '#', Block.mGlowStone))
  self.addShapedRecipe(initItemInstance(Item.mClock, 1), " # ", "#X#", " # ", definition('#', Item.mGoldIngot, 'X', Item.mRedStone))
  self.addShapedRecipe(initItemInstance(Item.mCompass, 1), " # ", "#X#", " # ", definition('#', Item.mIronIngot, 'X', Item.mRedStone))
  self.addShapedRecipe(initItemInstance(Block.mStoneButton, 1, 5), "#", definition('#', initItemInstance(Block.mStone)))
  self.addShapedRecipe(initItemInstance(Block.mWoodButton, 1, 5), "#", definition('#', Block.mWoodPlanks))
  self.addShapedRecipe(initItemInstance(Block.mStonePressurePlate, 1), "##", definition('#', initItemInstance(Block.mStone)))
  self.addShapedRecipe(initItemInstance(Block.mWoodPressurePlate, 1), "##", definition('#', Block.mWoodPlanks))
  self.addShapedRecipe(initItemInstance(Block.mLightWeightedPressurePlate, 1), "GG", definition('G', Item.mGoldIngot))
  self.addShapedRecipe(initItemInstance(Block.mHeavyWeightedPressurePlate, 1), "II", definition('I', Item.mIronIngot))
  self.addShapedRecipe(initItemInstance(Block.mDispenser, 1, 3), "###", "#X#", "#R#", definition('#', Block.mCobblestone, 'X', initItemInstance(Item.mBow, 1, 0x7fff), 'R', Item.mRedStone))
  self.addShapedRecipe(initItemInstance(Block.mDropper, 1, 3), "###", "# #", "#R#", definition('#', Block.mCobblestone, 'R', Item.mRedStone))
  self.addShapedRecipe(initItemInstance(Item.mHopper, 1), "I I", "ICI", " I ", definition('I', Item.mIronIngot, 'C', Block.mChest))
  self.addShapedRecipe(initItemInstance(Block.mObserver, 1), "###", "RRQ", "###", definition('#', Block.mCobblestone, 'Q', Item.mNetherQuartz, 'R', Item.mRedStone))
  self.addShapedRecipe(initItemInstance(Block.mPiston, 1), "TTT", "#X#", "#R#", definition('#', Block.mCobblestone, 'X', Item.mIronIngot, 'R', Item.mRedStone, 'T', Block.mWoodPlanks))
  self.addShapedRecipe(initItemInstance(Block.mStickyPiston, 1), "S", "P", definition('S', Item.mSlimeBall, 'P', Block.mPiston))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 0), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 0), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 0), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 15)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 1), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 1), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 1), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 14)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 2), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 2), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 2), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 13)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 3), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 3), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 3), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 12)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 4), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 4), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 4), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 11)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 5), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 5), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 5), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 10)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 6), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 6), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 6), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 9)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 7), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 7), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 7), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 8)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 8), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 8), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 8), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 7)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 9), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 9), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 9), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 6)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 10), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 10), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 10), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 5)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 11), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 11), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 11), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 4)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 12), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 12), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 12), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 3)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 13), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 13), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 13), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 2)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 14), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 14), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 14), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 1)))
  self.addShapedRecipe(initItemInstance(Item.mBed, 1, 15), "###", "XXX", definition('#', initItemInstance(Block.mWool, 1, 15), 'X', Block.mWoodPlanks))
  self.addShapelessRecipe(initItemInstance(Item.mBed, 1, 15), definition('\0', initItemInstance(Item.mBed, 1, 0x7fff), '\0', initItemInstance(Item.mDye_powder, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mEnchantingTable, 1), " B ", "D#D", "###", definition('#', Block.mObsidian, 'B', Item.mBook, 'D', Item.mDiamond))
  self.addShapedRecipe(initItemInstance(Item.mLeather, 1), "##", "##", definition('#', Item.mRabbitHide))
  self.addShapedRecipe(initItemInstance(Item.mComparator, 1), " # ", "#X#", "III", definition('#', Block.mLitRedStoneTorch, 'X', Item.mNetherQuartz, 'I', Block.mStone))
  self.addShapedRecipe(initItemInstance(Item.mTNTMinecart, 1), "#", "X", definition('#', Block.mTNT, 'X', Item.mMinecart))
  self.addShapedRecipe(initItemInstance(Item.mItemFrame, 1), "###", "#X#", "###", definition('#', Item.mStick, 'X', Item.mLeather))
  self.addShapelessRecipe(initItemInstance(Item.mEnderEye, 1), definition('\0', Item.mBlazePowder, '\0', Item.mEnderpearl))
  self.addShapedRecipe(initItemInstance(Item.mEndCrystal, 1), "###", "#E#", "#G#", definition('#', Block.mGlass, 'E', Item.mEnderEye, 'G', Item.mGhast_tear))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 0), "##", definition('#', initItemInstance(Block.mWool, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 15), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 1), "##", definition('#', initItemInstance(Block.mWool, 1, 1)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 14), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 1)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 2), "##", definition('#', initItemInstance(Block.mWool, 1, 2)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 13), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 2)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 3), "##", definition('#', initItemInstance(Block.mWool, 1, 3)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 12), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 3)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 4), "##", definition('#', initItemInstance(Block.mWool, 1, 4)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 11), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 4)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 5), "##", definition('#', initItemInstance(Block.mWool, 1, 5)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 10), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 5)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 6), "##", definition('#', initItemInstance(Block.mWool, 1, 6)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 9), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 6)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 7), "##", definition('#', initItemInstance(Block.mWool, 1, 7)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 8), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 7)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 8), "##", definition('#', initItemInstance(Block.mWool, 1, 8)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 7), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 8)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 9), "##", definition('#', initItemInstance(Block.mWool, 1, 9)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 6), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 9)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 10), "##", definition('#', initItemInstance(Block.mWool, 1, 10)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 5), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 10)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 11), "##", definition('#', initItemInstance(Block.mWool, 1, 11)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 4), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 11)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 12), "##", definition('#', initItemInstance(Block.mWool, 1, 12)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 3), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 12)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 13), "##", definition('#', initItemInstance(Block.mWool, 1, 13)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 2), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 13)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 14), "##", definition('#', initItemInstance(Block.mWool, 1, 14)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 1), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 14)))
  self.addShapedRecipe(initItemInstance(Block.mWoolCarpet, 3, 15), "##", definition('#', initItemInstance(Block.mWool, 1, 15)))
  self.addShapedRecipe(initItemInstance(Block.mStainedClay, 8, 0), "###", "#X#", "###", definition('#', Block.mHardenedClay, 'X', initItemInstance(Item.mDye_powder, 1, 15)))
  self.addShapedRecipe(initItemInstance(Block.mSlimeBlock, 1), "SSS", "SSS", "SSS", definition('S', Item.mSlimeBall))
  self.addShapedRecipe(initItemInstance(Block.mMagmaBlock, 1), "MM", "MM", definition('M', Item.mMagma_cream))
  self.addShapedRecipe(initItemInstance(Block.mNetherWartBlock, 1), "WWW", "WWW", "WWW", definition('W', Item.mNether_wart))
  self.addSingleIngredientRecipeItem(initItemInstance(Item.mSlimeBall, 9), initItemInstance(Block.mSlimeBlock))
  self.addShapelessRecipe(initItemInstance(Item.mFireCharge, 3), definition('\0', Item.mBlazePowder, '\0', Item.mCoal, '\0', Item.mSulphur))
  self.addShapelessRecipe(initItemInstance(Item.mFireCharge, 3), definition('\0', Item.mBlazePowder, '\0', initItemInstance(Item.mCoal, 1, 1), '\0', Item.mSulphur))
  self.addShapedRecipe(initItemInstance(Item.mLead, 2), "~~ ", "~O ", "  ~", definition('~', Item.mString, 'O', Item.mSlimeBall))
  self.addShapedRecipe(initItemInstance(Item.mLeatherHorseArmor, 1), "X X", "XXX", "X X", definition('X', Item.mLeather))
  self.addShapedRecipe(initItemInstance(Block.mPrismarine, 1), "##", "##", definition('#', Item.mPrismarineShard))
  self.addShapedRecipe(initItemInstance(Block.mPrismarine, 1, 2), "###", "###", "###", definition('#', Item.mPrismarineShard))
  self.addShapedRecipe(initItemInstance(Item.mString, 9), "#", definition('#', Block.mWeb))
  self.addShapedRecipe(initItemInstance(Block.mPrismarine, 1, 1), "###", "#S#", "###", definition('#', Item.mPrismarineShard, 'S', initItemInstance(Item.mDye_powder, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mSeaLantern, 1), "#S#", "SSS", "#S#", definition('#', Item.mPrismarineShard, 'S', Item.mPrismarineCrystals))

proc clearRecipes(self: Recipes) {.impl: "recipes_clearRecipes".} =
  for i in 0 ..< self.recipes.len:
    self.recipes[i] = nil
  self.recipes.setLen(0)

proc addMapRecipes(self: Recipes) {.impl: "recipes_addMapRecipes".} =
  self.addShapedRecipe(initItemInstance(Item.mEmptyMap, 1, 1), "###", "###", "###", definition('#', initItemInstance(Item.mPaper, 1)))
  self.addShapedRecipe(initItemInstance(Item.mEmptyMap, 1, 2), "###", "#W#", "###", definition('#', initItemInstance(Item.mPaper, 1), 'W', initItemInstance(Item.mCompass, 1)))
  self.addMultiRecipe(newMapCloningRecipe())
  self.addMultiRecipe(newMapExtendingRecipe())
  self.addMultiRecipe(newMapUpgradingRecipe())

proc addRepairItemRecipe(self: Recipes, recipe: RepairItemRecipe) {.impl: "recipes_addRepairItemRecipe".} =
  self.recipes.add(recipe)

proc addShapedRecipe(self: Recipes, res: ItemInstance, row0: string, types: seq[RecipesType]) {.impl: "recipes_addShapedRecipe".} =
  self.addShapedRecipe(res, @[row0], types)

proc addShapelessRecipe(self: Recipes, res: ItemInstance, types: seq[RecipesType]) {.impl: "recipes_addShapelessRecipe".} =
  var ingredients: seq[ItemInstance] = @[]
  for t in types:
    ingredients.add(initItemInstance(typeInstance(t)))
  let results = @[initItemInstance(res)]
  let recipe = newShapelessRecipe(ingredients, results, nil)
  recipe.generateUUID()
  self.recipes.add(recipe)

proc addShapedRecipe(self: Recipes, res: ItemInstance, row0: string, row1: string, types: seq[RecipesType]) {.impl: "recipes_addShapedRecipeV2".} =
  self.addShapedRecipe(res, Recipes.Shape(row0, row1), types)

proc addFenceAndGateRecipes(self: Recipes) {.impl: "recipes_addFenceAndGateRecipes".} =
  self.addFenceRecipes()
  self.addGateRecipes()

proc addShapedRecipe(self: Recipes, res: ItemInstance, row0: string, row1: string, row2: string, types: seq[RecipesType]) {.impl: "recipes_addShapedRecipeV3".} =
  self.addShapedRecipe(res, Recipes.Shape(row0, row1, row2), types)

proc addWoodDoorRecipes(self: Recipes) {.impl: "recipes_addWoodDoorRecipes".} =
  self.addShapedRecipe(initItemInstance(Item.mDoor_wood, 3), "##", "##", "##", definition('#', initItemInstance(Block.mWoodPlanks, 1, 0)))
  self.addShapedRecipe(initItemInstance(Item.mDoor_spruce, 3), "##", "##", "##", definition('#', initItemInstance(Block.mWoodPlanks, 1, 1)))
  self.addShapedRecipe(initItemInstance(Item.mDoor_birch, 3), "##", "##", "##", definition('#', initItemInstance(Block.mWoodPlanks, 1, 2)))
  self.addShapedRecipe(initItemInstance(Item.mDoor_jungle, 3), "##", "##", "##", definition('#', initItemInstance(Block.mWoodPlanks, 1, 3)))
  self.addShapedRecipe(initItemInstance(Item.mDoor_acacia, 3), "##", "##", "##", definition('#', initItemInstance(Block.mWoodPlanks, 1, 4)))
  self.addShapedRecipe(initItemInstance(Item.mDoor_darkoak, 3), "##", "##", "##", definition('#', initItemInstance(Block.mWoodPlanks, 1, 5)))

proc addShapedRecipe(self: Recipes, results: seq[ItemInstance], shape: seq[string], types: seq[RecipesType]) {.impl: "recipes_addShapedRecipeV4".} =
  if shape.len == 0:
    return
  var pattern = ""
  let width = int32(shape[0].len)
  for row in shape:
    pattern.add(row)
  var keys: seq[char] = @[]
  var values: seq[ItemInstance] = @[]
  for t in types:
    let inst = typeInstance(t)
    if t.c notin keys:
      keys.add(t.c)
      values.add(initItemInstance(inst))
  let height = int32(shape.len)
  let total = height *% width
  var ingredients: seq[ItemInstance] = @[]
  if total != 0:
    for i in 0 ..< int(cast[uint32](total)):
      ingredients.add(initItemInstance())
    for i in 0 ..< int(total):

      let c = if i < pattern.len: pattern[i] else: '\0'
      let at = keys.find(c)
      if at >= 0:
        discard ingredients[i].assign(values[at])
  let recipe = newShapedRecipe(width, height, ingredients, results, nil)
  recipe.generateUUID()
  self.recipes.add(recipe)

proc Shape(T: typedesc[Recipes], row0: string, row1: string, row2: string): seq[string] {.impl: "recipes_Shape".} =
  @[row0, row1, row2]

proc addShapedRecipe(self: Recipes, res: ItemInstance, shape: seq[string], types: seq[RecipesType]) {.impl: "recipes_addShapedRecipeV5".} =
  self.addShapedRecipe(@[initItemInstance(res)], shape, types)

proc Shape(T: typedesc[Recipes], row0: string): seq[string] {.impl: "recipes_ShapeV2".} =
  @[row0]

proc addStairRecipies(self: Recipes) {.impl: "recipes_addStairRecipies".} =
  self.addWoodStairsRecipes()
  self.addStoneStairsRecipes()

proc addSingleIngredientRecipeItem(self: Recipes, res: ItemInstance, ingredient: ItemInstance) {.impl: "recipes_addSingleIngredientRecipeItem".} =
  self.addShapedRecipe(res, "#", definition('#', initItemInstance(ingredient)))

proc Shape(T: typedesc[Recipes], row0: string, row1: string): seq[string] {.impl: "recipes_ShapeV3".} =
  @[row0, row1]

proc addDirectShapedRecipe(self: Recipes, recipe: ShapedRecipe) {.impl: "recipes_addDirectShapedRecipe".} =
  self.recipes.add(recipe)

proc addMultiRecipe(self: Recipes, recipe: MultiRecipe) {.impl: "recipes_addMultiRecipe".} =
  self.recipes.add(recipe)

proc addDirectShapelessRecipe(self: Recipes, recipe: ShapelessRecipe) {.impl: "recipes_addDirectShapelessRecipe".} =
  self.recipes.add(recipe)

proc getRecipeFor(self: Recipes, inst: ItemInstance): Recipe {.impl: "recipes_getRecipeFor".} =
  for recipe in self.recipes:
    let results = recipe.getResultItem()
    if results[].len != 0 and inst.item != nil and results[][0].item == inst.item:
      let wanted = MapItem.getMapId(inst)
      if MapItem.getMapId(results[][0]) == wanted:
        return recipe
  nil

proc getInstance(T: typedesc[Recipes]): Recipes {.impl: "recipes_getInstance".} =
  if Recipes.mInstance == nil:
    let created = newRecipes()
    Recipes.mInstance = created
  Recipes.mInstance

proc teardownRecipes(T: typedesc[Recipes]) {.impl: "recipes_teardownRecipes".} =
  let old = Recipes.mInstance
  Recipes.mInstance = nil
  if old != nil:
    old.clearRecipes()
  FurnaceRecipes.teardownFurnaceRecipes()

proc getRecipes(self: Recipes): ptr seq[Recipe] {.impl: "recipes_getRecipes".} =
  addr self.recipes

proc addFenceRecipes(self: Recipes) {.impl: "recipes_addFenceRecipes".} =
  self.addShapedRecipe(initItemInstance(Block.mFence, 3, 0), "W#W", "W#W", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mFence, 3, 1), "W#W", "W#W", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 1)))
  self.addShapedRecipe(initItemInstance(Block.mFence, 3, 2), "W#W", "W#W", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 2)))
  self.addShapedRecipe(initItemInstance(Block.mFence, 3, 3), "W#W", "W#W", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 3)))
  self.addShapedRecipe(initItemInstance(Block.mFence, 3, 4), "W#W", "W#W", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 4)))
  self.addShapedRecipe(initItemInstance(Block.mFence, 3, 5), "W#W", "W#W", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 5)))

proc addGateRecipes(self: Recipes) {.impl: "recipes_addGateRecipes".} =
  self.addShapedRecipe(initItemInstance(Block.mFenceGateOak, 1), "#W#", "#W#", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mSpuceFenceGate, 1), "#W#", "#W#", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 1)))
  self.addShapedRecipe(initItemInstance(Block.mBirchFenceGate, 1), "#W#", "#W#", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 2)))
  self.addShapedRecipe(initItemInstance(Block.mJungleFenceGate, 1), "#W#", "#W#", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 3)))
  self.addShapedRecipe(initItemInstance(Block.mAcaciaFenceGate, 1), "#W#", "#W#", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 4)))
  self.addShapedRecipe(initItemInstance(Block.mDarkOakFenceGate, 1), "#W#", "#W#", definition('#', Item.mStick, 'W', initItemInstance(Block.mWoodPlanks, 1, 5)))

proc addWoodStairsRecipes(self: Recipes) {.impl: "recipes_addWoodStairsRecipes".} =
  self.addShapedRecipe(initItemInstance(Block.mOakStairs, 4, 0), "#  ", "## ", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 0)))
  self.addShapedRecipe(initItemInstance(Block.mSpruceStairs, 4), "#  ", "## ", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 1)))
  self.addShapedRecipe(initItemInstance(Block.mBirchStairs, 4), "#  ", "## ", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 2)))
  self.addShapedRecipe(initItemInstance(Block.mJungleStairs, 4), "#  ", "## ", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 3)))
  self.addShapedRecipe(initItemInstance(Block.mAcaciaStairs, 4), "#  ", "## ", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 4)))
  self.addShapedRecipe(initItemInstance(Block.mDarkOakStairs, 4), "#  ", "## ", "###", definition('#', initItemInstance(Block.mWoodPlanks, 1, 5)))

proc addStoneStairsRecipes(self: Recipes) {.impl: "recipes_addStoneStairsRecipes".} =
  self.addOneStoneStairRecipe(Block.mStoneStairs, Block.mCobblestone)
  self.addOneStoneStairRecipe(Block.mBrickStairs, Block.mBrick)
  self.addOneStoneStairRecipe(Block.mSandstoneStairs, Block.mSandStone)
  self.addOneStoneStairRecipe(Block.mRedSandstoneStairs, Block.mRedSandstone)
  self.addOneStoneStairRecipe(Block.mStoneBrickStairs, Block.mStoneBrick)
  self.addOneStoneStairRecipe(Block.mQuartzStairs, Block.mQuartzBlock)
  self.addOneStoneStairRecipe(Block.mNetherBrickStairs, Block.mNetherBrick)
  self.addOneStoneStairRecipe(Block.mPurpurStairs, Block.mPurpurBlock)

proc addOneStoneStairRecipe(self: Recipes, stairs: Block, material: Block) {.impl: "recipes_addOneStoneStairRecipe".} =
  self.addShapedRecipe(initItemInstance(stairs, 4), "#  ", "## ", "###", definition('#', material))

proc addShulkerBoxRecipe(self: Recipes, res: ItemInstance, types: seq[RecipesType]) {.impl: "recipes_addShulkerBoxRecipe".} =
  var ingredients: seq[ItemInstance] = @[]
  for t in types:
    ingredients.add(initItemInstance(typeInstance(t)))
  let results = @[initItemInstance(res)]
  self.recipes.add(newShulkerBoxRecipe(ingredients, results, nil))
