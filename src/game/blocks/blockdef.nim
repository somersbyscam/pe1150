import std/strutils
import api

proc nextFloat(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc registerBlock[T: Block](b: T): Block =
  Block.mOwnedBlocks.add b
  Block.mBlocks[b.blockId.value] = b
  let lower = Util.toLower(b.name)
  if lower.len != 0:
    Block.mBlockLookupMap[lower] = b
  b

proc sqr3(px, py, pz, ax, ay, az: float32): float32 =
  (pz - az) * (pz - az) + (px - ax) * (px - ax) + (py - ay) * (py - ay)

proc isValidAuxValue(self: Block, aux: int32): bool {.impl: "blockdef_isValidAuxValue".} =
  true

proc waterSpreadCausesSpawn(self: Block): bool {.impl: "blockdef_waterSpreadCausesSpawn".} =
  true

proc shouldConnectToRedstone(self: Block, region: BlockSource, pos: BlockPos, direction: int32): bool {.impl: "blockdef_shouldConnectToRedstone".} =
  false

proc handleRain(self: Block, region: BlockSource, pos: BlockPos, downfall: float32) {.impl: "blockdef_handleRain".} =
  discard

proc onRedstoneUpdate(self: Block, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "blockdef_onRedstoneUpdate".} =
  discard

proc onMove(self: Block, region: BlockSource, fromPos: BlockPos, toPos: BlockPos) {.impl: "blockdef_onMove".} =
  discard

proc detachesOnPistonMove(self: Block, region: BlockSource, pos: BlockPos): bool {.impl: "blockdef_detachesOnPistonMove".} =
  false

proc onLoaded(self: Block, region: BlockSource, pos: BlockPos) {.impl: "blockdef_onLoaded".} =
  discard

proc getRedstoneProperty(self: Block, region: BlockSource, pos: BlockPos): BlockProperty {.impl: "blockdef_getRedstoneProperty".} =
  self.properties

proc initBlocks(T: typedesc[Block]) {.impl: "blockdef_initBlocks".} =
  Block.mOwnedBlocks.setLen(0)
  for i in 0 ..< 256:
    Block.mBlocks[i] = nil
  Block.mTranslucency[0] = 1'f32
  var b: Block
  b = registerBlock(newAirBlock("air", 0, Material.getMaterial(MaterialType(0))))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setAllowsRunes(true)
  Block.mAir = b
  b = registerBlock(newStoneBlock("stone", 1))
  b = b.setDestroyTime(1.5'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  Block.mStone = b
  b = registerBlock(newGrassBlock("grass", 2))
  b = b.setMapColor(Color(r: 0.49803925'f32, g: 0.69803923'f32, b: 0.21960786'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.6'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mGrass = b
  b = registerBlock(newDirtBlock("dirt", 3))
  b = b.setMapColor(Color(r: 0.5921569'f32, g: 0.427451'f32, b: 0.3019608'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 1)
  Block.mDirt = b
  b = registerBlock(newBlock("cobblestone", 4, Material.getMaterial(MaterialType(3))))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mCobblestone = b
  b = registerBlock(newWoodBlock("planks", 5))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  Block.mWoodPlanks = b
  b = registerBlock(newSapling("sapling", 6))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b = b.addBlockState(BlockStateBlockStates(0), 1)
  Block.mSapling = b
  b = registerBlock(newBedrockBlock("bedrock", 7))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b = b.addProperty(BlockProperty(0x1000000))
  b.setCategory(CreativeItemCategory(1))
  Block.mBedrock = b
  b = registerBlock(newLiquidBlockDynamic("flowing_water", 8, Material.getMaterial(MaterialType(5))))
  b = b.setDestroyTime(100.0'f32)
  b = b.setLightBlock(Brightness(value: 3))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(21), 4)
  Block.mFlowingWater = b
  b = registerBlock(newLiquidBlockStatic("water", 9, b.blockId, Material.getMaterial(MaterialType(5))))
  b = b.setDestroyTime(100.0'f32)
  b = b.setLightBlock(Brightness(value: 3))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(21), 4)
  Block.mStillWater = b
  b = registerBlock(newLiquidBlockDynamic("flowing_lava", 10, Material.getMaterial(MaterialType(6))))
  b = b.setDestroyTime(100.0'f32)
  b = b.setLightEmission(1.0'f32)
  b = b.setLightBlock(Brightness(value: 15))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(21), 4)
  Block.mFlowingLava = b
  b = registerBlock(newLiquidBlockStatic("lava", 11, b.blockId, Material.getMaterial(MaterialType(6))))
  b = b.setDestroyTime(100.0'f32)
  b = b.setLightEmission(1.0'f32)
  b = b.setLightBlock(Brightness(value: 15))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(21), 4)
  Block.mStillLava = b
  b = registerBlock(newSandBlock("sand", 12))
  b = b.setMapColor(Color(r: 0.9686275'f32, g: 0.91372555'f32, b: 0.6392157'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 1)
  Block.mSand = b
  b = registerBlock(newGravelBlock("gravel", 13))
  b = b.setMapColor(Color(r: 0.43921572'f32, g: 0.43921572'f32, b: 0.43921572'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.6'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mGravel = b
  b = registerBlock(newOreBlock("gold_ore", 14))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mGoldOre = b
  b = registerBlock(newOreBlock("iron_ore", 15))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mIronOre = b
  b = registerBlock(newOreBlock("coal_ore", 16))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mCoalOre = b
  b = registerBlock(newOldLogBlock("log", 17))
  b = b.setDestroyTime(2.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mLog = b
  b = registerBlock(newOldLeafBlock("leaves", 18))
  b = b.setDestroyTime(0.2'f32)
  b = b.setLightBlock(Brightness(value: 1))
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  b = b.addBlockState(BlockStateBlockStates(39), 1)
  b = b.addBlockState(BlockStateBlockStates(29), 1)
  Block.mLeaves = b
  b = registerBlock(newSpongeBlock("sponge", 19, Material.getMaterial(MaterialType(10))))
  b.setCategory(CreativeItemCategory(2))
  b = b.setDestroyTime(0.6'f32)
  b = b.setExplodeable(1.0'f32)
  Block.mSponge = b
  b = registerBlock(newGlassBlock("glass", 20, Material.getMaterial(MaterialType(16)), false))
  b = b.setDestroyTime(0.3'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mGlass = b
  b = registerBlock(newOreBlock("lapis_ore", 21))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mLapisOre = b
  b = registerBlock(newBlock("lapis_block", 22, Material.getMaterial(MaterialType(3))))
  b = b.setMapColor(Color(r: 0.2901961'f32, g: 0.5019608'f32, b: 1.0'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mLapisBlock = b
  b = registerBlock(newDispenserBlock("dispenser", 23))
  b = b.setDestroyTime(3.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(38), 1)
  Block.mDispenser = b
  b = registerBlock(newSandStoneBlock("sandstone", 24))
  b = b.setDestroyTime(0.8'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  Block.mSandStone = b
  b = registerBlock(newNoteBlock("noteblock", 25))
  b = b.setDestroyTime(0.8'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mNote = b
  b = registerBlock(newBedBlock("bed", 26))
  b = b.setDestroyTime(0.2'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(25), 1)
  b = b.addBlockState(BlockStateBlockStates(18), 1)
  Block.mBed = b
  b = registerBlock(newPoweredRailBlock("golden_rail", 27))
  b = b.setDestroyTime(0.7'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(32), 3)
  b = b.addBlockState(BlockStateBlockStates(31), 1)
  Block.mGoldenRail = b
  b = registerBlock(newDetectorRailBlock("detector_rail", 28))
  b = b.setDestroyTime(0.7'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(32), 3)
  b = b.addBlockState(BlockStateBlockStates(31), 1)
  Block.mDetectorRail = b
  b = registerBlock(newPistonBlock("sticky_piston", 29, PistonBlockType(1)))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mStickyPiston = b
  b = registerBlock(newWebBlock("web", 30))
  b = b.setLightBlock(Brightness(value: 1))
  b = b.setDestroyTime(4.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mWeb = b
  b = registerBlock(newTallGrass("tallgrass", 31))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  Block.mTallgrass = b
  b = registerBlock(newDeadBush("deadbush", 32))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mDeadBush = b
  b = registerBlock(newPistonBlock("piston", 33, PistonBlockType(0)))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mPiston = b
  b = registerBlock(newPistonArmBlock("pistonArmCollision", 34))
  b = b.setDestroyTime(0.5'f32)
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mPistonArm = b
  b = registerBlock(newClothBlock("wool", 35))
  b = b.setDestroyTime(0.8'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 4)
  Block.mWool = b
  b = registerBlock(newFlowerBlock("yellow_flower", 37, FlowerBlockType(0)))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 4)
  Block.mYellowFlower = b
  b = registerBlock(newFlowerBlock("red_flower", 38, FlowerBlockType(1)))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 4)
  Block.mRedFlower = b
  b = registerBlock(newMushroomBlock("brown_mushroom", 39))
  b = b.setDestroyTime(0.0'f32)
  b = b.setLightEmission(0.125'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mBrownMushroom = b
  b = registerBlock(newMushroomBlock("red_mushroom", 40))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mRedMushroom = b
  b = registerBlock(newMetalBlock("gold_block", 41))
  b = b.setMapColor(Color(r: 0.9803922'f32, g: 0.9333334'f32, b: 0.3019608'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mGoldBlock = b
  b = registerBlock(newMetalBlock("iron_block", 42))
  b = b.setMapColor(Color(r: 0.654902'f32, g: 0.654902'f32, b: 0.654902'f32, a: 0.0'f32))
  b = b.setDestroyTime(5.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mIronBlock = b
  b = registerBlock(newStoneSlabBlock("double_stone_slab", 43, true))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b = b.addBlockState(BlockStateBlockStates(37), 1)
  b = b.setAllowsRunes(true)
  Block.mDoubleStoneSlab = b
  b = registerBlock(newStoneSlabBlock("stone_slab", 44, false))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b = b.addBlockState(BlockStateBlockStates(37), 1)
  b = b.setAllowsRunes(true)
  Block.mStoneSlab = b
  b = registerBlock(newBlock("brick_block", 45, Material.getMaterial(MaterialType(3))))
  b = b.setMapColor(Color(r: 0.6'f32, g: 0.20000002'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mBrick = b
  b = registerBlock(newTntBlock("tnt", 46))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(14), 1)
  Block.mTNT = b
  b = registerBlock(newBookshelfBlock("bookshelf", 47))
  b = b.setDestroyTime(1.5'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mBookshelf = b
  b = registerBlock(newBlock("mossy_cobblestone", 48, Material.getMaterial(MaterialType(3))))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mMossyCobblestone = b
  b = registerBlock(newObsidianBlock("obsidian", 49, false))
  b = b.setMapColor(Color(r: 0.098039225'f32, g: 0.098039225'f32, b: 0.098039225'f32, a: 0.0'f32))
  b = b.setDestroyTime(35.0'f32)
  b = b.setExplodeable(2000.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mObsidian = b
  b = registerBlock(newTorchBlock("torch", 50))
  b = b.setDestroyTime(0.0'f32)
  b = b.setLightEmission(0.9375'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mTorch = b
  b = registerBlock(newMobSpawnerBlock("mob_spawner", 52))
  b = b.setDestroyTime(5.0'f32)
  b = b.setLightBlock(Brightness(value: 0))
  b.setCategory(CreativeItemCategory(2))
  Block.mMobSpawner = b
  b = registerBlock(newStairBlock("oak_stairs", 53, Block.mWoodPlanks, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mOakStairs = b
  b = registerBlock(newChestBlock("chest", 54, ChestBlockChestType(0), MaterialType(2)))
  b.setCategory(CreativeItemCategory(2))
  b = b.setDestroyTime(2.5'f32)
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mChest = b
  b = registerBlock(newRedStoneWireBlock("redstone_wire", 55))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(33), 4)
  Block.mRedStoneDust = b
  b = registerBlock(newOreBlock("diamond_ore", 56))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mDiamondOre = b
  b = registerBlock(newMetalBlock("diamond_block", 57))
  b = b.setMapColor(Color(r: 0.36078432'f32, g: 0.8588236'f32, b: 0.8352942'f32, a: 0.0'f32))
  b = b.setDestroyTime(5.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mDiamondBlock = b
  b = registerBlock(newWorkbenchBlock("crafting_table", 58))
  b = b.setDestroyTime(2.5'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mWorkBench = b
  b = registerBlock(newCropBlock("wheat", 59))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(4))
  b = b.addBlockState(BlockStateBlockStates(17), 3)
  Block.mWheatCrop = b
  b = registerBlock(newFarmBlock("farmland", 60))
  b = b.setDestroyTime(0.6'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(22), 3)
  Block.mFarmland = b
  b = registerBlock(newFurnaceBlock("furnace", 61, false))
  b = b.setDestroyTime(3.5'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mFurnace = b
  b = registerBlock(newFurnaceBlock("lit_furnace", 62, true))
  b = b.setDestroyTime(3.5'f32)
  b = b.setLightEmission(0.875'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mLitFurnace = b
  b = registerBlock(newSignBlock("standing_sign", 63, true))
  b = b.setDestroyTime(1.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mSign = b
  b = registerBlock(newDoorBlock("wooden_door", 64, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(0)))
  b = b.setMapColor(Color(r: 0.56078434'f32, g: 0.4666667'f32, b: 0.28235295'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(11), 1)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(10), 1)
  Block.mWoodenDoor = b
  b = registerBlock(newLadderBlock("ladder", 65))
  b = b.setDestroyTime(0.4'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mLadder = b
  b = registerBlock(newRailBlock("rail", 66))
  b = b.setDestroyTime(0.7'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(32), 4)
  Block.mRail = b
  b = registerBlock(newStairBlock("stone_stairs", 67, Block.mCobblestone, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mStoneStairs = b
  b = registerBlock(newSignBlock("wall_sign", 68, false))
  b = b.setDestroyTime(1.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mWallSign = b
  b = registerBlock(newLeverBlock("lever", 69))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  Block.mLever = b
  b = registerBlock(newPressurePlateBlock("stone_pressure_plate", 70, Material.getMaterial(MaterialType(3)), PressurePlateBlockSensitivity(1)))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(33), 4)
  b = b.setAllowsRunes(true)
  Block.mStonePressurePlate = b
  b = registerBlock(newDoorBlock("iron_door", 71, Material.getMaterial(MaterialType(4)), DoorBlockDoorType(6)))
  b = b.setMapColor(Color(r: 0.654902'f32, g: 0.654902'f32, b: 0.654902'f32, a: 0.0'f32))
  b = b.setDestroyTime(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(11), 1)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(10), 1)
  Block.mIronDoor = b
  b = registerBlock(newPressurePlateBlock("wooden_pressure_plate", 72, Material.getMaterial(MaterialType(2)), PressurePlateBlockSensitivity(0)))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(33), 4)
  b = b.setAllowsRunes(true)
  Block.mWoodPressurePlate = b
  b = registerBlock(newRedStoneOreBlock("redstone_ore", 73, false))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mRedStoneOre = b
  b = registerBlock(newRedStoneOreBlock("lit_redstone_ore", 74, true))
  b = b.setDestroyTime(3.0'f32)
  b = b.setLightEmission(0.625'f32)
  b = b.setExplodeable(5.0'f32)
  Block.mLitRedStoneOre = b
  b = registerBlock(newRedstoneTorchBlock("unlit_redstone_torch", 75, false))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mUnlitRedStoneTorch = b
  b = registerBlock(newRedstoneTorchBlock("redstone_torch", 76, true))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.setLightEmission(0.5'f32)
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mLitRedStoneTorch = b
  b = registerBlock(newStoneButtonBlock("stone_button", 77))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(5), 1)
  Block.mStoneButton = b
  b = registerBlock(newTopSnowBlock("snow_layer", 78))
  b = b.setDestroyTime(0.1'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(19), 3)
  b = b.addBlockState(BlockStateBlockStates(7), 1)
  b = b.setAllowsRunes(true)
  Block.mTopSnow = b
  b = registerBlock(newIceBlock("ice", 79, false))
  b = b.setDestroyTime(0.5'f32)
  b = b.setLightBlock(Brightness(value: 3))
  b.setCategory(CreativeItemCategory(1))
  Block.mIce = b
  b = registerBlock(newSnowBlock("snow", 80))
  b = b.setDestroyTime(0.2'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mSnow = b
  b = registerBlock(newCactusBlock("cactus", 81))
  b = b.setDestroyTime(0.4'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(1), 4)
  Block.mCactus = b
  b = registerBlock(newClayBlock("clay", 82))
  b = b.setDestroyTime(0.6'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mClay = b
  b = registerBlock(newReedBlock("reeds", 83))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(1), 4)
  Block.mReeds = b
  b = registerBlock(newFenceBlock("fence", 85, Material.getMaterial(MaterialType(2))))
  b = b.setMapColor(WoodBlock.getWoodMaterialColor(WoodBlockType(0)))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  Block.mFence = b
  b = registerBlock(newPumpkinBlock("pumpkin", 86, false))
  b = b.setMapColor(Color(r: 0.8470589'f32, g: 0.49803925'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(1.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mPumpkin = b
  b = registerBlock(newBlock("netherrack", 87, Material.getMaterial(MaterialType(3))))
  b = b.setMapColor(Color(r: 0.43921572'f32, g: 0.007843138'f32, b: 0.0'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.4'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addProperty(BlockProperty(0x8000000))
  Block.mNetherrack = b
  b = registerBlock(newSoulSandBlock("soul_sand", 88))
  b = b.setMapColor(Color(r: 0.40000004'f32, g: 0.29803923'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mSoulSand = b
  b = registerBlock(newLightGemBlock("glowstone", 89, Material.getMaterial(MaterialType(16))))
  b = b.setDestroyTime(0.3'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.setLightEmission(1.0'f32)
  Block.mGlowStone = b
  b = registerBlock(newPortalBlock("portal", 90))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setLightEmission(0.75'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(3), 2)
  Block.mPortal = b
  b = registerBlock(newPumpkinBlock("lit_pumpkin", 91, true))
  b = b.setMapColor(Color(r: 0.8470589'f32, g: 0.49803925'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(1.0'f32)
  b = b.setLightEmission(1.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mLitPumpkin = b
  b = registerBlock(newCakeBlock("cake", 92))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(4))
  b = b.addBlockState(BlockStateBlockStates(4), 3)
  Block.mCake = b
  b = registerBlock(newRepeaterBlock("unpowered_repeater", 93, false))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(34), 2)
  Block.mUnpoweredRepeater = b
  b = registerBlock(newRepeaterBlock("powered_repeater", 94, true))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.setLightEmission(0.5'f32)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(34), 2)
  Block.mPoweredRepeater = b
  b = registerBlock(newInvisibleBlock("invisibleBedrock", 95, Material.getMaterial(MaterialType(3))))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b = b.addProperty(BlockProperty(0x1000000))
  b.setCategory(CreativeItemCategory(6))
  Block.mInvisibleBedrock = b
  b = registerBlock(newTrapDoorBlock("trapdoor", 96, Material.getMaterial(MaterialType(2))))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.setAllowsRunes(true)
  Block.mTrapdoor = b
  b = registerBlock(newMonsterEggBlock("monster_egg", 97))
  b = b.setDestroyTime(0.75'f32)
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b.setCategory(CreativeItemCategory(2))
  Block.mMonsterStoneEgg = b
  b = registerBlock(newMultiTextureBlock("stonebrick", 98, Material.getMaterial(MaterialType(3))))
  b = b.setDestroyTime(1.5'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  Block.mStoneBrick = b
  b = registerBlock(newHugeMushroomBlock("brown_mushroom_block", 99, Material.getMaterial(MaterialType(2)), HugeMushroomBlockType(0)))
  b = b.setMapColor(Color(r: 0.5921569'f32, g: 0.427451'f32, b: 0.3019608'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.2'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mBrownMushroomBlock = b
  b = registerBlock(newHugeMushroomBlock("red_mushroom_block", 100, Material.getMaterial(MaterialType(2)), HugeMushroomBlockType(1)))
  b = b.setMapColor(Color(r: 0.6'f32, g: 0.20000002'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.2'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mRedMushroomBlock = b
  b = registerBlock(newThinFenceBlock("iron_bars", 101, Material.getMaterial(MaterialType(4)), true))
  b = b.setMapColor(Color(r: 0.654902'f32, g: 0.654902'f32, b: 0.654902'f32, a: 0.0'f32))
  b = b.setDestroyTime(5.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mIronFence = b
  b = registerBlock(newThinFenceBlock("glass_pane", 102, Material.getMaterial(MaterialType(16)), false))
  b = b.setDestroyTime(0.3'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mGlassPane = b
  b = registerBlock(newMelonBlock("melon_block", 103))
  b = b.setDestroyTime(1.0'f32)
  b = b.setMapColor(Color(r: 0.49803925'f32, g: 0.8000001'f32, b: 0.098039225'f32, a: 0.0'f32))
  b.setCategory(CreativeItemCategory(2))
  Block.mMelon = b
  b = registerBlock(newStemBlock("pumpkin_stem", 104, Block.mPumpkin))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(17), 3)
  Block.mPumpkinStem = b
  b = registerBlock(newStemBlock("melon_stem", 105, Block.mMelon))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(17), 3)
  Block.mMelonStem = b
  b = registerBlock(newVineBlock("vine", 106))
  b = b.setDestroyTime(0.2'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(41), 4)
  Block.mVine = b
  b = registerBlock(newFenceGateBlock("fence_gate", 107, WoodBlockType(0)))
  b = b.setMapColor(WoodBlock.getWoodMaterialColor(WoodBlockType(0)))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(20), 1)
  Block.mFenceGateOak = b
  b = registerBlock(newStairBlock("brick_stairs", 108, Block.mBrick, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mBrickStairs = b
  b = registerBlock(newStairBlock("stone_brick_stairs", 109, Block.mStoneBrick, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mStoneBrickStairs = b
  b = registerBlock(newMyceliumBlock("mycelium", 110))
  b = b.setMapColor(Color(r: 0.49803925'f32, g: 0.24705884'f32, b: 0.69803923'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.6'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mMycelium = b
  b = registerBlock(newWaterlilyBlock("waterlily", 111))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mWaterlily = b
  b = registerBlock(newBlock("nether_brick", 112, Material.getMaterial(MaterialType(3))))
  b = b.setMapColor(Color(r: 0.43921572'f32, g: 0.007843138'f32, b: 0.0'f32, a: 0.0'f32))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b.unk24 = 2.0'f32
  Block.mNetherBrick = b
  b = registerBlock(newFenceBlock("nether_brick_fence", 113, Material.getMaterial(MaterialType(3))))
  b = b.setMapColor(Color(r: 0.43921572'f32, g: 0.007843138'f32, b: 0.0'f32, a: 0.0'f32))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  Block.mNetherFence = b
  b = registerBlock(newStairBlock("nether_brick_stairs", 114, Block.mNetherBrick, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mNetherBrickStairs = b
  b = registerBlock(newNetherWartBlock("nether_wart", 115))
  b = b.setMapColor(Color(r: 0.6'f32, g: 0.20000002'f32, b: 0.20000002'f32, a: 0.0'f32))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(1), 2)
  Block.mNetherWart = b
  b = registerBlock(newEnchantingTableBlock("enchanting_table", 116))
  b = b.setMapColor(Color(r: 0.6'f32, g: 0.20000002'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setExplodeable(2000.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mEnchantingTable = b
  b = registerBlock(newBrewingStandBlock("brewing_stand", 117))
  b = b.setDestroyTime(0.5'f32)
  b = b.setLightBlock(Brightness(value: 3))
  Block.mBrewingStand = b
  b = registerBlock(newCauldronBlock("cauldron", 118))
  b = b.setDestroyTime(2.0'f32)
  b = b.setLightBlock(Brightness(value: 3))
  b.setCategory(CreativeItemCategory(2))
  b = b.setNameId("cauldron")
  b = b.addBlockState(BlockStateBlockStates(16), 3)
  Block.mCauldron = b
  b = registerBlock(newEndPortalBlock("end_portal", 119))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b.setCategory(CreativeItemCategory(6))
  Block.mEndPortal = b
  b = registerBlock(newEndPortalFrameBlock("end_portal_frame", 120))
  b = b.setMapColor(Color(r: 0.40000004'f32, g: 0.49803925'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(13), 1)
  Block.mEndPortalFrame = b
  b = registerBlock(newBlock("end_stone", 121, Material.getMaterial(MaterialType(3))))
  b = b.setMapColor(Color(r: 0.9686275'f32, g: 0.91372555'f32, b: 0.6392157'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(15.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mEndStone = b
  b = registerBlock(newDragonEggBlock("dragon_egg", 122))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.setLightEmission(0.125'f32)
  Block.mDragonEgg = b
  b = registerBlock(newRedstoneLampBlock("redstone_lamp", 123, false))
  b = b.setDestroyTime(0.3'f32)
  b.setCategory(CreativeItemCategory(3))
  Block.mUnlitRedStoneLamp = b
  b = registerBlock(newRedstoneLampBlock("lit_redstone_lamp", 124, true))
  b = b.setDestroyTime(0.3'f32)
  Block.mLitRedStoneLamp = b
  b = registerBlock(newDropperBlock("dropper", 125))
  b = b.setDestroyTime(3.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(38), 1)
  Block.mDropper = b
  b = registerBlock(newActivatorRailBlock("activator_rail", 126))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(32), 3)
  b = b.addBlockState(BlockStateBlockStates(31), 1)
  Block.mActivatorRail = b
  b = registerBlock(newCocoaBlock("cocoa", 127))
  b = b.setDestroyTime(0.2'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(1), 2)
  Block.mCocoa = b
  b = registerBlock(newStairBlock("sandstone_stairs", 128, Block.mSandStone, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mSandstoneStairs = b
  b = registerBlock(newOreBlock("emerald_ore", 129))
  b.setCategory(CreativeItemCategory(1))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  Block.mEmeraldOre = b
  b = registerBlock(newEnderChestBlock("ender_chest", 130))
  b = b.setDestroyTime(22.5'f32)
  b = b.setExplodeable(1000.0'f32)
  b = b.setLightEmission(0.5'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mEnderChest = b
  b = registerBlock(newTripWireHookBlock("tripwire_hook", 131))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(2), 1)
  b = b.addBlockState(BlockStateBlockStates(30), 1)
  Block.mTripwireHook = b
  b = registerBlock(newTripWireBlock("tripWire", 132))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(30), 1)
  b = b.addBlockState(BlockStateBlockStates(35), 1)
  b = b.addBlockState(BlockStateBlockStates(2), 1)
  b = b.addBlockState(BlockStateBlockStates(9), 1)
  Block.mTripwire = b
  b = registerBlock(newMetalBlock("emerald_block", 133))
  b = b.setMapColor(Color(r: 0.0'f32, g: 0.85098046'f32, b: 0.227451'f32, a: 0.0'f32))
  b.setCategory(CreativeItemCategory(2))
  b = b.setDestroyTime(5.0'f32)
  b = b.setExplodeable(10.0'f32)
  Block.mEmeraldBlock = b
  b = registerBlock(newStairBlock("spruce_stairs", 134, Block.mWoodPlanks, 1))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mSpruceStairs = b
  b = registerBlock(newStairBlock("birch_stairs", 135, Block.mWoodPlanks, 2))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mBirchStairs = b
  b = registerBlock(newStairBlock("jungle_stairs", 136, Block.mWoodPlanks, 3))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mJungleStairs = b
  b = registerBlock(newCommandBlock("command_block", 137, CommandBlockMode(0)))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b = b.addProperty(BlockProperty(0x1000000))
  b.setCategory(CreativeItemCategory(5))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(6), 1)
  Block.mCommandBlock = b
  b = registerBlock(newBeaconBlock("beacon", 138))
  b = b.setMapColor(Color(r: 0.36078432'f32, g: 0.8588236'f32, b: 0.8352942'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b = b.setLightEmission(0.9375'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addProperty(BlockProperty(0x1000000))
  Block.mBeacon = b
  b = registerBlock(newWallBlock("cobblestone_wall", 139, Block.mCobblestone))
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 1)
  Block.mCobblestoneWall = b
  b = registerBlock(newFlowerPotBlock("flower_pot", 140))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mFlowerPot = b
  b = registerBlock(newCarrotBlock("carrots", 141))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(17), 3)
  Block.mCarrotCrop = b
  b = registerBlock(newPotatoBlock("potatoes", 142))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(17), 3)
  Block.mPotatoCrop = b
  b = registerBlock(newWoodButtonBlock("wooden_button", 143))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(5), 1)
  Block.mWoodButton = b
  b = registerBlock(newSkullBlock("skull", 144))
  b = b.setDestroyTime(1.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(23), 1)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  Block.mSkull = b
  b = registerBlock(newAnvilBlock("anvil", 145, Material.getMaterial(MaterialType(4))))
  b = b.setDestroyTime(5.0'f32)
  b = b.setLightBlock(Brightness(value: 3))
  b.setCategory(CreativeItemCategory(2))
  b = b.setExplodeable(2000.0'f32)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(8), 2)
  Block.mAnvil = b
  b = registerBlock(newChestBlock("trapped_chest", 146, ChestBlockChestType(1), MaterialType(2)))
  b.setCategory(CreativeItemCategory(2))
  b = b.setDestroyTime(2.5'f32)
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mTrappedChest = b
  b = registerBlock(newWeightedPressurePlateBlock("light_weighted_pressure_plate", 147, Material.getMaterial(MaterialType(4)), 15))
  b = b.setMapColor(Color(r: 0.9803922'f32, g: 0.9333334'f32, b: 0.3019608'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(33), 4)
  b = b.setAllowsRunes(true)
  Block.mLightWeightedPressurePlate = b
  b = registerBlock(newWeightedPressurePlateBlock("heavy_weighted_pressure_plate", 148, Material.getMaterial(MaterialType(4)), 150))
  b = b.setMapColor(Color(r: 0.654902'f32, g: 0.654902'f32, b: 0.654902'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(33), 4)
  b = b.setAllowsRunes(true)
  Block.mHeavyWeightedPressurePlate = b
  b = registerBlock(newComparatorBlock("unpowered_comparator", 149, false))
  b = b.setDestroyTime(0.0'f32)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(27), 1)
  b = b.addBlockState(BlockStateBlockStates(28), 1)
  Block.mUnpoweredComparator = b
  b = registerBlock(newComparatorBlock("powered_comparator", 150, true))
  b = b.setDestroyTime(0.0'f32)
  b = b.setLightEmission(0.5'f32)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(27), 1)
  b = b.addBlockState(BlockStateBlockStates(28), 1)
  Block.mPoweredComparator = b
  b = registerBlock(newDaylightDetectorBlock("daylight_detector", 151, false))
  b = b.setDestroyTime(0.2'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(33), 4)
  b = b.setAllowsRunes(true)
  Block.mDaylightDetector = b
  b = registerBlock(newRedstoneBlock("redstone_block", 152))
  b = b.setMapColor(Color(r: 1.0'f32, g: 0.0'f32, b: 0.0'f32, a: 0.0'f32))
  b.setCategory(CreativeItemCategory(2))
  b = b.setDestroyTime(5.0'f32)
  b = b.setExplodeable(10.0'f32)
  Block.mRedstoneBlock = b
  b = registerBlock(newOreBlock("quartz_ore", 153))
  b = b.setMapColor(Color(r: 0.43921572'f32, g: 0.007843138'f32, b: 0.0'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mQuartzOre = b
  b = registerBlock(newHopperBlock("hopper", 154))
  b = b.setDestroyTime(3.0'f32)
  b = b.setLightBlock(Brightness(value: 3))
  b = b.setExplodeable(8.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(36), 1)
  Block.mHopper = b
  b = registerBlock(newQuartzBlockBlock("quartz_block", 155))
  b = b.setMapColor(Color(r: 1.0'f32, g: 0.98823535'f32, b: 0.9607844'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.8'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mQuartzBlock = b
  b = registerBlock(newStairBlock("quartz_stairs", 156, b, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mQuartzStairs = b
  b = registerBlock(newWoodSlabBlock("double_wooden_slab", 157, true))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b = b.addBlockState(BlockStateBlockStates(37), 1)
  b = b.setAllowsRunes(true)
  Block.mDoubleWoodenSlab = b
  b = registerBlock(newWoodSlabBlock("wooden_slab", 158, false))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b = b.addBlockState(BlockStateBlockStates(37), 1)
  b = b.setAllowsRunes(true)
  Block.mWoodenSlab = b
  b = registerBlock(newColoredBlock("stained_hardened_clay", 159, Material.getMaterial(MaterialType(3))))
  b = b.setDestroyTime(1.25'f32)
  b = b.setExplodeable(7.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 4)
  Block.mStainedClay = b
  b = registerBlock(newThinFenceBlock("stained_glass_pane", 160, Material.getMaterial(MaterialType(16)), false))
  b = b.setDestroyTime(0.3'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mStainedGlassPane = b
  b = registerBlock(newNewLeafBlock("leaves2", 161))
  b = b.setDestroyTime(0.2'f32)
  b = b.setLightBlock(Brightness(value: 1))
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  b = b.addBlockState(BlockStateBlockStates(39), 1)
  b = b.addBlockState(BlockStateBlockStates(29), 1)
  Block.mLeaves2 = b
  b = registerBlock(newNewLogBlock("log2", 162))
  b = b.setDestroyTime(2.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mLog2 = b
  b = registerBlock(newStairBlock("acacia_stairs", 163, Block.mWoodPlanks, 4))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mAcaciaStairs = b
  b = registerBlock(newStairBlock("dark_oak_stairs", 164, Block.mWoodPlanks, 5))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mDarkOakStairs = b
  b = registerBlock(newSlimeBlock("slime", 165, Material.getMaterial(MaterialType(31))))
  b = b.setMapColor(Color(r: 0.49803925'f32, g: 0.69803923'f32, b: 0.21960786'f32, a: 0.0'f32))
  b = b.setLightBlock(Brightness(value: 0))
  b.setCategory(CreativeItemCategory(2))
  Block.mSlimeBlock = b
  b = registerBlock(newTrapDoorBlock("iron_trapdoor", 167, Material.getMaterial(MaterialType(4))))
  b = b.setDestroyTime(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.setAllowsRunes(true)
  Block.mIronTrapdoor = b
  b = registerBlock(newPrismarineBlock("prismarine", 168))
  b = b.setDestroyTime(1.5'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mPrismarine = b
  b = registerBlock(newSeaLanternBlock("seaLantern", 169))
  b = b.setDestroyTime(0.3'f32)
  b = b.setExplodeable(0.5'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.setLightEmission(1.0'f32)
  Block.mSeaLantern = b
  b = registerBlock(newHayBlockBlock("hay_block", 170))
  b = b.setMapColor(Color(r: 0.8980393'f32, g: 0.8980393'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mHayBlock = b
  b = registerBlock(newWoolCarpetBlock("carpet", 171))
  b = b.setDestroyTime(0.1'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.setLightBlock(Brightness(value: 0))
  b = b.setAllowsRunes(true)
  Block.mWoolCarpet = b
  b = registerBlock(newBlock("hardened_clay", 172, Material.getMaterial(MaterialType(3))))
  b = b.setMapColor(Color(r: 0.8470589'f32, g: 0.49803925'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(1.25'f32)
  b = b.setExplodeable(7.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mHardenedClay = b
  b = registerBlock(newMetalBlock("coal_block", 173))
  b = b.setMapColor(Color(r: 0.098039225'f32, g: 0.098039225'f32, b: 0.098039225'f32, a: 0.0'f32))
  b = b.setDestroyTime(5.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mCoalBlock = b
  b = registerBlock(newIceBlock("packed_ice", 174, true))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mPackedIce = b
  b = registerBlock(newDoublePlantBlock("double_plant", 175))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(12), 3)
  b = b.addBlockState(BlockStateBlockStates(11), 1)
  Block.mDoublePlant = b
  b = registerBlock(newDaylightDetectorBlock("daylight_detector_inverted", 178, true))
  b = b.setDestroyTime(0.2'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(33), 4)
  b = b.setAllowsRunes(true)
  Block.mDaylightDetectorInverted = b
  b = registerBlock(newSandStoneBlock("red_sandstone", 179))
  b = b.setMapColor(Color(r: 0.8470589'f32, g: 0.49803925'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.8'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  Block.mRedSandstone = b
  b = registerBlock(newStairBlock("red_sandstone_stairs", 180, b, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mRedSandstoneStairs = b
  b = registerBlock(newStoneSlabBlock2("double_stone_slab2", 181, true))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b = b.addBlockState(BlockStateBlockStates(37), 1)
  b = b.setAllowsRunes(true)
  Block.mDoubleStoneSlab2 = b
  b = registerBlock(newStoneSlabBlock2("stone_slab2", 182, false))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 3)
  b = b.addBlockState(BlockStateBlockStates(37), 1)
  b = b.setAllowsRunes(true)
  Block.mStoneSlab2 = b
  b = registerBlock(newFenceGateBlock("spruce_fence_gate", 183, WoodBlockType(1)))
  b = b.setMapColor(WoodBlock.getWoodMaterialColor(WoodBlockType(1)))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(20), 1)
  Block.mSpuceFenceGate = b
  b = registerBlock(newFenceGateBlock("birch_fence_gate", 184, WoodBlockType(2)))
  b = b.setMapColor(WoodBlock.getWoodMaterialColor(WoodBlockType(2)))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(20), 1)
  Block.mBirchFenceGate = b
  b = registerBlock(newFenceGateBlock("jungle_fence_gate", 185, WoodBlockType(3)))
  b = b.setMapColor(WoodBlock.getWoodMaterialColor(WoodBlockType(3)))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(20), 1)
  Block.mJungleFenceGate = b
  b = registerBlock(newFenceGateBlock("dark_oak_fence_gate", 186, WoodBlockType(5)))
  b = b.setMapColor(WoodBlock.getWoodMaterialColor(WoodBlockType(5)))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(20), 1)
  Block.mDarkOakFenceGate = b
  b = registerBlock(newFenceGateBlock("acacia_fence_gate", 187, WoodBlockType(4)))
  b = b.setMapColor(WoodBlock.getWoodMaterialColor(WoodBlockType(4)))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(20), 1)
  Block.mAcaciaFenceGate = b
  b = registerBlock(newCommandBlock("repeating_command_block", 188, CommandBlockMode(1)))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b = b.addProperty(BlockProperty(0x1000000))
  b.setCategory(CreativeItemCategory(5))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(6), 1)
  Block.mRepeatingCommandBlock = b
  b = registerBlock(newCommandBlock("chain_command_block", 189, CommandBlockMode(2)))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b = b.addProperty(BlockProperty(0x1000000))
  b.setCategory(CreativeItemCategory(5))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  b = b.addBlockState(BlockStateBlockStates(6), 1)
  Block.mChainCommandBlock = b
  b = registerBlock(newDoorBlock("spruce_door", 193, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(1)))
  b = b.setMapColor(Color(r: 0.5058824'f32, g: 0.3372549'f32, b: 0.19215688'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(11), 1)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(10), 1)
  Block.mWoodenDoorSpruce = b
  b = registerBlock(newDoorBlock("birch_door", 194, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(2)))
  b = b.setMapColor(Color(r: 0.9686275'f32, g: 0.91372555'f32, b: 0.6392157'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(11), 1)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(10), 1)
  Block.mWoodenDoorBirch = b
  b = registerBlock(newDoorBlock("jungle_door", 195, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(3)))
  b = b.setMapColor(Color(r: 0.5921569'f32, g: 0.427451'f32, b: 0.3019608'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(11), 1)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(10), 1)
  Block.mWoodenDoorJungle = b
  b = registerBlock(newDoorBlock("acacia_door", 196, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(4)))
  b = b.setMapColor(Color(r: 0.8470589'f32, g: 0.49803925'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(11), 1)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(10), 1)
  Block.mWoodenDoorAcacia = b
  b = registerBlock(newDoorBlock("dark_oak_door", 197, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(5)))
  b = b.setMapColor(Color(r: 0.40000004'f32, g: 0.29803923'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(26), 1)
  b = b.addBlockState(BlockStateBlockStates(11), 1)
  b = b.resetBitsUsed()
  b = b.addBlockState(BlockStateBlockStates(10), 1)
  Block.mWoodenDoorDarkOak = b
  b = registerBlock(newGrassPathBlock("grass_path", 198))
  b = b.setDestroyTime(0.65'f32)
  Block.mGrassPathBlock = b
  b = registerBlock(newItemFrameBlock("frame", 199))
  b.setCategory(CreativeItemCategory(2))
  b = b.setDestroyTime(0.25'f32)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mItemFrame = b
  b = registerBlock(newChorusFlowerBlock("chorus_flower", 200))
  b = b.setDestroyTime(0.4'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mChorusFlowerBlock = b
  b = registerBlock(newQuartzBlockBlock("purpur_block", 201))
  b = b.setMapColor(Color(r: 0.69803923'f32, g: 0.29803923'f32, b: 0.8470589'f32, a: 0.0'f32))
  b = b.setDestroyTime(1.5'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.setExplodeable(10.0'f32)
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mPurpurBlock = b
  b = registerBlock(newStairBlock("purpur_stairs", 203, b, 0))
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  b = b.addBlockState(BlockStateBlockStates(40), 1)
  Block.mPurpurStairs = b
  b = registerBlock(newBlock("end_bricks", 206, Material.getMaterial(MaterialType(3))))
  b = b.setDestroyTime(0.8'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mEndBrick = b
  b = registerBlock(newFrostedIceBlock("frosted_ice", 207, false))
  b = b.setDestroyTime(0.5'f32)
  b = b.setLightBlock(Brightness(value: 3))
  b.setCategory(CreativeItemCategory(6))
  Block.mFrostedIce = b
  b = registerBlock(newEndRodBlock("end_rod", 208))
  b = b.setDestroyTime(0.0'f32)
  b = b.setLightEmission(0.9375'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mEndRod = b
  b = registerBlock(newEndGatewayBlock("end_gateway", 209))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b.setCategory(CreativeItemCategory(6))
  Block.mEndGateway = b
  b = registerBlock(newMagmaBlock("magma", 213))
  b = b.setDestroyTime(0.5'f32)
  b = b.setExplodeable(2.5'f32)
  b = b.setLightEmission(0.2'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addProperty(BlockProperty(0x8000000))
  Block.mMagmaBlock = b
  b = registerBlock(newBlock("nether_wart_block", 214, Material.getMaterial(MaterialType(35))))
  b = b.setMapColor(Color(r: 0.6'f32, g: 0.20000002'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(1.0'f32)
  b = b.setExplodeable(5.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mNetherWartBlock = b
  b = registerBlock(newBlock("red_nether_brick", 215, Material.getMaterial(MaterialType(3))))
  b = b.setMapColor(Color(r: 0.6'f32, g: 0.20000002'f32, b: 0.20000002'f32, a: 0.0'f32))
  b = b.setDestroyTime(2.0'f32)
  b = b.setExplodeable(10.0'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mRedNetherBrick = b
  b = registerBlock(newRotatedPillarBlock("bone_block", 216, Material.getMaterial(MaterialType(3))))
  b = b.setDestroyTime(2.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(24), 2)
  b = b.addBlockState(BlockStateBlockStates(12), 2)
  Block.mBoneBlock = b
  b = registerBlock(newShulkerBoxBlock("shulker_box", 218))
  b = b.setDestroyTime(2.5'f32)
  b = b.setExplodeable(1000.0'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mShulkerBox = b
  b = registerBlock(newGlazedTerracottaBlock("purple_glazed_terracotta", 219))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.purple")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaPurple = b
  b = registerBlock(newGlazedTerracottaBlock("white_glazed_terracotta", 220))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.white")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaWhite = b
  b = registerBlock(newGlazedTerracottaBlock("orange_glazed_terracotta", 221))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.orange")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaOrange = b
  b = registerBlock(newGlazedTerracottaBlock("magenta_glazed_terracotta", 222))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.magenta")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaMagenta = b
  b = registerBlock(newGlazedTerracottaBlock("light_blue_glazed_terracotta", 223))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.light_blue")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaLightBlue = b
  b = registerBlock(newGlazedTerracottaBlock("yellow_glazed_terracotta", 224))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.yellow")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaYellow = b
  b = registerBlock(newGlazedTerracottaBlock("lime_glazed_terracotta", 225))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.lime")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaLime = b
  b = registerBlock(newGlazedTerracottaBlock("pink_glazed_terracotta", 226))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.pink")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaPink = b
  b = registerBlock(newGlazedTerracottaBlock("gray_glazed_terracotta", 227))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.gray")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaGray = b
  b = registerBlock(newGlazedTerracottaBlock("silver_glazed_terracotta", 228))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.silver")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaSilver = b
  b = registerBlock(newGlazedTerracottaBlock("cyan_glazed_terracotta", 229))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.cyan")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaCyan = b
  b = registerBlock(newGlazedTerracottaBlock("blue_glazed_terracotta", 231))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.blue")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaBlue = b
  b = registerBlock(newGlazedTerracottaBlock("brown_glazed_terracotta", 232))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.brown")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaBrown = b
  b = registerBlock(newGlazedTerracottaBlock("green_glazed_terracotta", 233))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.green")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaGreen = b
  b = registerBlock(newGlazedTerracottaBlock("red_glazed_terracotta", 234))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.red")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaRed = b
  b = registerBlock(newGlazedTerracottaBlock("black_glazed_terracotta", 235))
  b = b.setDestroyTime(1.4'f32)
  b = b.setNameId("glazedTerracotta.black")
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mGlazedTerracottaBlack = b
  b = registerBlock(newConcreteBlock("concrete", 236))
  b = b.setDestroyTime(1.8'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 4)
  Block.mConcrete = b
  b = registerBlock(newConcretePowderBlock("concretePowder", 237))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(24), 4)
  Block.mConcretePowder = b
  b = registerBlock(newChorusPlantBlock("chorus_plant", 240))
  b = b.setMapColor(Color(r: 0.49803925'f32, g: 0.24705884'f32, b: 0.69803923'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.4'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mChorusPlantBlock = b
  b = registerBlock(newGlassBlock("stained_glass", 241, Material.getMaterial(MaterialType(16)), false))
  b = b.setDestroyTime(0.3'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mStainedGlass = b
  b = registerBlock(newPodzolBlock("podzol", 243))
  b = b.setMapColor(Color(r: 0.5921569'f32, g: 0.427451'f32, b: 0.3019608'f32, a: 0.0'f32))
  b = b.setDestroyTime(0.5'f32)
  b.setCategory(CreativeItemCategory(1))
  Block.mPodzol = b
  b = registerBlock(newBeetrootBlock("beetroot", 244))
  b = b.setDestroyTime(0.0'f32)
  b.setCategory(CreativeItemCategory(2))
  b = b.addBlockState(BlockStateBlockStates(17), 3)
  Block.mBeetrootCrop = b
  b = registerBlock(newStonecutterBlock("stonecutter", 245))
  b = b.setDestroyTime(2.5'f32)
  b.setCategory(CreativeItemCategory(2))
  Block.mStonecutterBench = b
  b = registerBlock(newObsidianBlock("glowingobsidian", 246, true))
  b = b.setDestroyTime(10.0'f32)
  b = b.setLightEmission(0.875'f32)
  b = b.setExplodeable(2000.0'f32)
  b.setCategory(CreativeItemCategory(6))
  Block.mGlowingObsidian = b
  b = registerBlock(newNetherReactorBlock("netherreactor", 247, Material.getMaterial(MaterialType(4))))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(6))
  Block.mNetherReactor = b
  b = registerBlock(newBlock("info_update", 248, Material.getMaterial(MaterialType(1))))
  b = b.setDestroyTime(1.0'f32)
  b.setCategory(CreativeItemCategory(6))
  Block.mInfoUpdateGame1 = b
  b = registerBlock(newBlock("info_update2", 249, Material.getMaterial(MaterialType(1))))
  b = b.setDestroyTime(1.0'f32)
  b.setCategory(CreativeItemCategory(6))
  Block.mInfoUpdateGame2 = b
  b = registerBlock(newMovingBlock("movingBlock", 250))
  b = b.setDestroyTime(-1.0'f32)
  b = b.setExplodeable(6000000.0'f32)
  b.setCategory(CreativeItemCategory(6))
  Block.mMovingBlock = b
  b = registerBlock(newObserverBlock("observer", 251))
  b = b.setDestroyTime(3.0'f32)
  b.setCategory(CreativeItemCategory(3))
  b = b.addBlockState(BlockStateBlockStates(15), 3)
  Block.mObserver = b
  b = registerBlock(newBlock("reserved6", 255, Material.getMaterial(MaterialType(1))))
  b.setCategory(CreativeItemCategory(6))
  Block.mInfoReserved6 = b
  b = registerBlock(newFireBlock("fire", 51))
  b = b.setDestroyTime(0.0'f32)
  b = b.setLightEmission(1.0'f32)
  b.setCategory(CreativeItemCategory(1))
  b = b.addBlockState(BlockStateBlockStates(1), 4)
  Block.mFire = b
  for i in 1 ..< 256:
    if Block.mBlocks[i] == nil:
      b = registerBlock(newBlock($i, int32(i), Material.getMaterial(MaterialType(0))))
      b = b.setDestroyTime(0.0'f32)
      b.setCategory(CreativeItemCategory(6))
      b = b.setBlockProperty(BlockProperty(0x20000000))
  for blk in Block.mOwnedBlocks:
    discard blk.init()
  TopSnowBlock.registerRecoverableBlock(Block.mTallgrass.blockId)
  TopSnowBlock.registerRecoverableBlock(Block.mYellowFlower.blockId)
  TopSnowBlock.registerRecoverableBlock(Block.mRedFlower.blockId)
  TopSnowBlock.registerRecoverableBlock(Block.mBrownMushroom.blockId)
  TopSnowBlock.registerRecoverableBlock(Block.mRedMushroom.blockId)

proc setCategory(self: Block, category: CreativeItemCategory) {.impl: "blockdef_setCategory".} =
  self.creativeCategory = category

proc setNameId(self: Block, name: string): Block {.impl: "blockdef_setNameId".} =
  self.descriptionId = "tile." & name
  self

proc getBlockState(self: Block, state: BlockStateBlockStates): BlockState {.impl: "blockdef_getBlockState".} =
  self.blockStates[int32(state)]

proc teardownBlocks(T: typedesc[Block]) {.impl: "blockdef_teardownBlocks".} =
  for i in 0 ..< 256:
    Block.mBlocks[i] = nil
  Block.mOwnedBlocks.setLen(0)
  Block.mBlockLookupMap.clear()

proc transformToValidBlockId(T: typedesc[Block], id: BlockID): BlockID {.impl: "blockdef_transformToValidBlockId".} =
  if id.value == 0 or Block.mBlocks[id.value] != nil:
    return id
  Block.mInfoUpdateGame2.blockId

proc transformToValidBlockId(T: typedesc[Block], id: BlockID, pos: BlockPos): BlockID {.impl: "blockdef_transformToValidBlockIdV2".} =
  if id.value == 0 or Block.mBlocks[id.value] != nil:
    return id
  if ((pos.y +% pos.x +% pos.z) and 1) != 0:
    Block.mInfoUpdateGame1.blockId
  else:
    Block.mInfoUpdateGame2.blockId

proc construct(self: Block, name: string, id: int32, material: Material) {.impl: "blockdef_construct".} =
  self.blockId = BlockID(value: uint8(id and 0xff))
  self.descriptionId = if name.len == 0: "" else: Block.BLOCK_DESCRIPTION_PREFIX & name
  self.name = name
  self.canBuildOver = false
  self.renderLayer = BlockRenderLayer(3)
  self.properties = BlockProperty(0x200000)
  self.blockEntityType = BlockEntityType(0)
  self.unk20 = false
  self.unk24 = 1.0
  self.thickness = 0.0
  self.canSlide = false
  self.canInstatick = false
  self.gravity = 1.0
  self.material = material
  self.mapColor = material.getColor()
  self.friction = 0.6
  self.heavy = false
  self.particleQuantityScalar = 1.0
  self.destroyTime = 0.0
  self.explosionResistance = 0.0
  self.creativeCategory = CreativeItemCategory(0)
  self.allowsRunes = false
  self.unk61 = true
  self.visualShape = initAABB()
  self.bitsUsed = 0
  for i in 0 ..< self.blockStates.len:
    construct(self.blockStates[i])
  Block.mTranslucency[id and 0xff] = material.getTranslucency()
  Block.mSolid[self.blockId.value] = true
  Block.mPushesOutItems[self.blockId.value] = true
  Block.mLightBlock[self.blockId.value] = Brightness.MAX
  Block.mPushesOutItems[self.blockId.value] = true

proc setSolid(self: Block, solid: bool) {.impl: "blockdef_setSolid".} =
  Block.mSolid[self.blockId.value] = solid
  Block.mLightBlock[self.blockId.value] = (if solid: Brightness.MAX else: Brightness.MIN)
  Block.mPushesOutItems[self.blockId.value] = solid

proc destruct(self: Block) {.impl: "blockdef_destruct".} =
  discard

proc canSlide(self: Block): bool {.impl: "blockdef_canSlide".} =
  self.canSlide

proc canInstatick(self: Block): bool {.impl: "blockdef_canInstatick".} =
  self.canInstatick

proc getCreativeCategory(self: Block): CreativeItemCategory {.impl: "blockdef_getCreativeCategory".} =
  self.creativeCategory

proc getGravity(self: Block): float32 {.impl: "blockdef_getGravity".} =
  self.gravity

proc getMaterial(self: Block): Material {.impl: "blockdef_getMaterial".} =
  self.material

proc getMapColor(self: Block, region: BlockSource, pos: BlockPos): Color {.impl: "blockdef_getMapColor".} =
  self.mapColor

proc getMapColor(self: Block): Color {.impl: "blockdef_getMapColorV2".} =
  self.mapColor

proc getFriction(self: Block): float32 {.impl: "blockdef_getFriction".} =
  self.friction

proc getDestroySpeed(self: Block): float32 {.impl: "blockdef_getDestroySpeed".} =
  self.destroyTime

proc tick(self: Block, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "blockdef_tick".} =
  discard

proc animateTick(self: Block, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "blockdef_animateTick".} =
  discard

proc isType(self: Block, other: Block): bool {.impl: "blockdef_isType".} =
  self == other

proc setLightEmission(self: Block, emission: float32): Block {.impl: "blockdef_setLightEmission".} =
  Block.mLightEmission[self.blockId.value] = Brightness(value: uint8(ftoi(float32(Brightness.MAX.value) * emission) and 0xff))
  self

proc init(self: Block): Block {.impl: "blockdef_init".} =
  let id = self.blockId.value
  if Block.mTranslucency[id] < 0'f32:
    Block.mTranslucency[id] = self.material.getTranslucency()
  self

proc clip(self: Block, region: BlockSource, pos: BlockPos, a: Vec3, b: Vec3, isClipping: bool, clipData: int32, aabb: AABB): HitResult {.impl: "blockdef_clip".} =
  let o = initVec3(pos)
  let box = aabb.translated(Vec3(x: -o.x, y: -o.y, z: -o.z))
  let dx = b.x - a.x
  let ax = a.x - o.x
  let dy = b.y - a.y
  let ay = a.y - o.y
  let dz = b.z - a.z
  let az = a.z - o.z
  var hit: array[6, Vec3]
  var ok: array[6, bool]
  if 1.0000000116860974e-07'f32 <= dx * dx:
    var t = (box.min.x - ax) / dx
    if 0'f32 <= t and not (t > 1'f32):
      hit[0] = Vec3(x: t * dx + ax, y: t * dy + ay, z: t * dz + az)
      ok[0] = true
    t = (box.max.x - ax) / dx
    if 0'f32 <= t and not (t > 1'f32):
      hit[1] = Vec3(x: t * dx + ax, y: t * dy + ay, z: t * dz + az)
      ok[1] = true
  if 1.0000000116860974e-07'f32 <= dy * dy:
    var t = (box.min.y - ay) / dy
    if 0'f32 <= t and not (t > 1'f32):
      hit[2] = Vec3(x: t * dx + ax, y: t * dy + ay, z: t * dz + az)
      ok[2] = true
    t = (box.max.y - ay) / dy
    if 0'f32 <= t and not (t > 1'f32):
      hit[3] = Vec3(x: t * dx + ax, y: t * dy + ay, z: t * dz + az)
      ok[3] = true
  if 1.0000000116860974e-07'f32 <= dz * dz:
    var t = (box.min.z - az) / dz
    if 0'f32 <= t and not (t > 1'f32):
      hit[4] = Vec3(x: t * dx + ax, y: t * dy + ay, z: t * dz + az)
      ok[4] = true
    t = (box.max.z - az) / dz
    if 0'f32 <= t and not (t > 1'f32):
      hit[5] = Vec3(x: dx * t + ax, y: dy * t + ay, z: dz * t + az)
      ok[5] = true
  for i in 0 .. 1:
    if not (hit[i].y >= box.min.y) or box.max.y < hit[i].y or not (hit[i].z >= box.min.z) or box.max.z < hit[i].z:
      ok[i] = false
  for i in 2 .. 3:
    if not (hit[i].x >= box.min.x) or box.max.x < hit[i].x or not (hit[i].z >= box.min.z) or box.max.z < hit[i].z:
      ok[i] = false
  for i in 4 .. 5:
    if not (hit[i].x >= box.min.x) or box.max.x < hit[i].x or not (hit[i].y >= box.min.y) or box.max.y < hit[i].y:
      ok[i] = false
  var best = -1
  for i in 0 .. 5:
    if ok[i] and (best < 0 or
        not (sqr3(hit[i].x, hit[i].y, hit[i].z, ax, ay, az) >= sqr3(hit[best].x, hit[best].y, hit[best].z, ax, ay, az))):
      best = i
  if best < 0:
    return initHitResult(b)
  const faces = [4'i8, 5, 0, 1, 2, 3]
  initHitResult(pos, faces[best], Vec3(x: o.x + hit[best].x, y: o.y + hit[best].y, z: o.z + hit[best].z))

proc clip(self: Block, region: BlockSource, pos: BlockPos, a: Vec3, b: Vec3, isClipping: bool, clipData: int32): HitResult {.impl: "blockdef_clipV2".} =
  var buf = initAABB()
  discard self.getAABB(region, pos, buf, clipData, true, clipData)
  self.clip(region, pos, a, b, false, clipData, buf)

proc spawnResources(self: Block, region: BlockSource, pos: BlockPos, aux: int32, chance: float32, bonusLevel: int32) {.impl: "blockdef_spawnResources".} =
  let level = region.getLevel2()
  if not level.isClientSide():
    let count = self.getResourceCount(level.getRandom(), aux, bonusLevel)
    for i in 0 ..< count:
      if not (nextFloat(level.getRandom()) > chance):
        let id = self.getResource(level.getRandom(), aux, bonusLevel)
        if id > 0:
          let item = initItemInstance(id, 1, int32(self.getSpawnResourcesAuxValue(uint8(aux and 0xff))))
          discard self.popResource(region, pos, item)
    ExperienceOrb.spawnOrbs(region, initVec3(pos), self.getExperienceDrop(level.getRandom()), ExperienceOrbDropType(1), nil)

proc popResource(self: Block, region: BlockSource, pos: BlockPos, item: ItemInstance): Entity {.impl: "blockdef_popResource".} =
  let level = region.getLevel2()
  if level.isClientSide():
    return nil
  if not region.getLevel2().getGameRules().getBool(GameRules.DO_TILE_DROPS):
    return nil
  let fx = nextFloat(level.getRandom()) * 0.7'f32
  let ry = nextFloat(level.getRandom())
  let rz = nextFloat(level.getRandom())
  let spawner = region.getLevel2().getSpawner()
  let p = Vec3(x: float32(pos.x) + 0.15'f32 + fx,
               y: float32(pos.y) + 0.15'f32 + ry * 0.7'f32,
               z: float32(pos.z) + 0.15'f32 + rz * 0.7'f32)
  spawner[].spawnItem(region, item, nil, p, 10)

proc spawnBurnResources(self: Block, region: BlockSource, x: float32, y: float32, z: float32): bool {.impl: "blockdef_spawnBurnResources".} =
  false

proc destroy(self: Block, region: BlockSource, pos: BlockPos, aux: int32, entity: Entity) {.impl: "blockdef_destroy".} =
  discard

proc playerWillDestroy(self: Block, player: Player, pos: BlockPos, aux: int32): bool {.impl: "blockdef_playerWillDestroy".} =
  discard player.getRegion().setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, player)
  true

proc getIgnoresDestroyPermissions(self: Block, entity: Entity, pos: BlockPos): bool {.impl: "blockdef_getIgnoresDestroyPermissions".} =
  false

proc shouldRenderFace(self: Block, region: BlockSource, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "blockdef_shouldRenderFace".} =
  var top = false
  case face
  of 0:
    if not (0'f32 >= shape.min.y): return true
  of 1:
    if shape.max.y < 1'f32: return true
    top = true
  of 2:
    if not (0'f32 >= shape.min.z): return true
  of 3:
    if shape.max.z < 1'f32: return true
  of 4:
    if not (0'f32 >= shape.min.x): return true
  of 5:
    if shape.max.x < 1'f32: return true
  else:
    discard
  let blk = Block.mBlocks[region.getBlockAndData(pos).id.value]
  if blk == nil:
    return true
  if blk == Block.mInvisibleBedrock:
    return false
  if (int32(blk.properties) and 0x20) == 0:
    if top and (blk == Block.mTopSnow or blk == Block.mWoolCarpet):
      return false
    return not Block.mSolid[blk.blockId.value]
  not LeafBlock.isDeepLeafBlock(region, pos)

proc hasProperty(self: Block, property: BlockProperty): bool {.impl: "blockdef_hasProperty".} =
  (int32(self.properties) and int32(property)) != 0

proc isSolid(self: Block): bool {.impl: "blockdef_isSolid".} =
  Block.mSolid[self.blockId.value]

proc randomlyModifyPosition(self: Block, pos: BlockPos, seed: var int32): Vec3 {.impl: "blockdef_randomlyModifyPosition".} =
  seed = 0
  self.randomlyModifyPosition(pos)

proc randomlyModifyPosition(self: Block, pos: BlockPos): Vec3 {.impl: "blockdef_randomlyModifyPositionV2".} =
  initVec3(pos)

proc addCollisionShapes(self: Block, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "blockdef_addCollisionShapes".} =
  var box = initAABB()
  discard self.getCollisionShape(box, region, pos, entity)
  self.addAABB(box, intersectTestBox, shapes)

proc addAABB(self: Block, shape: AABB, intersectTestBox: ptr AABB, shapes: var seq[AABB]): bool {.impl: "blockdef_addAABB".} =
  if shape.isEmpty():
    return false
  if not intersectTestBox[].intersects(shape):
    return false
  shapes.add shape
  true

proc addAABBs(self: Block, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB]) {.impl: "blockdef_addAABBs".} =
  var buf = initAABB()
  let box = self.getAABB(region, pos, buf, 0, false, 0)
  discard self.addAABB(box, intersectTestBox, shapes)

proc pushesOutItems(self: Block): bool {.impl: "blockdef_pushesOutItems".} =
  Block.mPushesOutItems[self.blockId.value]

proc setPushesOutItems(self: Block, value: bool) {.impl: "blockdef_setPushesOutItems".} =
  Block.mPushesOutItems[self.blockId.value] = value

proc isUnbreakable(self: Block): bool {.impl: "blockdef_isUnbreakable".} =
  self.destroyTime < 0.0

proc isHeavy(self: Block): bool {.impl: "blockdef_isHeavy".} =
  self.heavy

proc canProvideSupport(self: Block, region: BlockSource, pos: BlockPos, face: int8, supportType: BlockSupportType): bool {.impl: "blockdef_canProvideSupport".} =
  let props = int32(self.properties)
  if face != 1:
    if not self.material.isSolidBlocking():
      return false
    if (props and 0x200000) == 0:
      return (props and 0x100000) != 0
    return true
  if (props and 0x80000) != 0:
    return true
  if self.material.isSolidBlocking() and Block.mSolid[self.blockId.value]:
    return true
  let data = region.getData(pos)
  if (props and 1) != 0:
    return (data and 4) != 0
  if (props and 2) != 0:
    return Block.mStoneSlab.blockStates[37].getBool(data)
  if (props and 0x80) != 0:
    return true
  if Block.mTopSnow != self:
    return false
  TopSnowBlock.dataIDToHeight(data) == TopSnowBlock.MAX_HEIGHT

proc getAABB(self: Block, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "blockdef_getAABB".} =
  bufferAABB = self.getVisualShape(region, pos, bufferAABB, false)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc mayPick(self: Block): bool {.impl: "blockdef_mayPick".} =
  true

proc mayPick(self: Block, region: BlockSource, aux: int32, liquid: bool): bool {.impl: "blockdef_mayPickV2".} =
  self.mayPick()

proc getResourceCount(self: Block, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "blockdef_getResourceCount".} =
  1

proc asItemInstance(self: Block, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "blockdef_asItemInstance".} =
  initItemInstance(self, 1, aux)

proc getResource(self: Block, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "blockdef_getResource".} =
  int32(self.blockId.value)

proc getExplosionResistance(self: Block, entity: Entity): float32 {.impl: "blockdef_getExplosionResistance".} =
  self.explosionResistance

proc use(self: Block, player: Player, pos: BlockPos): bool {.impl: "blockdef_use".} =
  false

proc getPlacementDataValue(self: Block, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "blockdef_getPlacementDataValue".} =
  itemValue

proc calcVariant(self: Block, region: BlockSource, pos: BlockPos, aux: uint8): uint8 {.impl: "blockdef_calcVariant".} =
  aux

proc isAttachedTo(self: Block, region: BlockSource, pos: BlockPos, outAttachedTo: var BlockPos): bool {.impl: "blockdef_isAttachedTo".} =
  false

proc attack(self: Block, player: Player, pos: BlockPos): bool {.impl: "blockdef_attack".} =
  true

proc handleEntityInside(self: Block, region: BlockSource, pos: BlockPos, entity: Entity, current: var Vec3) {.impl: "blockdef_handleEntityInside".} =
  discard

proc getColor(self: Block, aux: int32): int32 {.impl: "blockdef_getColor".} =
  -1

proc getColor(self: Block, region: BlockSource, pos: BlockPos, aux: uint8): int32 {.impl: "blockdef_getColorV2".} =
  -1

proc getColor(self: Block, region: BlockSource, pos: BlockPos): int32 {.impl: "blockdef_getColorV3".} =
  -1

proc getColorForParticle(self: Block, region: BlockSource, pos: BlockPos, aux: int32): int32 {.impl: "blockdef_getColorForParticle".} =
  self.getColor(region, pos, uint8(aux and 0xff))

proc isSeasonTinted(self: Block, region: BlockSource, pos: BlockPos): bool {.impl: "blockdef_isSeasonTinted".} =
  false

proc isSignalSource(self: Block): bool {.impl: "blockdef_isSignalSource".} =
  false

proc getDirectSignal(self: Block, region: BlockSource, pos: BlockPos, direction: int32): int32 {.impl: "blockdef_getDirectSignal".} =
  Redstone.SIGNAL_NONE

proc entityInside(self: Block, region: BlockSource, pos: BlockPos, entity: Entity) {.impl: "blockdef_entityInside".} =
  discard

proc playerDestroy(self: Block, player: Player, pos: BlockPos, aux: int32) {.impl: "blockdef_playerDestroy".} =
  let item = player.getSelectedItem()
  var bonus = 0'i32
  if item[].valid and item[].item != nil and not item[].isNull() and item[].isEnchanted():
    if self.canBeSilkTouched() and EnchantUtils.hasEnchant(0x10, item[]):
      let region = player.getRegion()
      discard self.popResource(region, pos, self.getSilkTouchItemInstance(uint8(aux and 0xff)))
      player.causeFoodExhaustion(FoodConstants.EXHAUSTION_MINE)
      return
    bonus = EnchantUtils.getEnchantLevel(0x12, item[])
  self.spawnResources(player.getRegion(), pos, aux, 1'f32, bonus)
  player.causeFoodExhaustion(FoodConstants.EXHAUSTION_MINE)

proc getSilkTouchItemInstance(self: Block, aux: uint8): ItemInstance {.impl: "blockdef_getSilkTouchItemInstance".} =
  initItemInstance(int32(self.blockId.value), 1, int32(self.getSpawnResourcesAuxValue(aux)))

proc canSurvive(self: Block, region: BlockSource, pos: BlockPos): bool {.impl: "blockdef_canSurvive".} =
  true

proc getExperienceDrop(self: Block, random: var Random): int32 {.impl: "blockdef_getExperienceDrop".} =
  0

proc canBeBuiltOver(self: Block, region: BlockSource, pos: BlockPos): bool {.impl: "blockdef_canBeBuiltOver".} =
  self.canBuildOver

proc getDescriptionId(self: Block): string {.impl: "blockdef_getDescriptionId".} =
  self.descriptionId

proc buildDescriptionName(self: Block, aux: uint8): string {.impl: "blockdef_buildDescriptionName".} =
  I18n.get(self.descriptionId & ".name")

proc triggerEvent(self: Block, region: BlockSource, pos: BlockPos, b0: int32, b1: int32) {.impl: "blockdef_triggerEvent".} =
  discard

proc setLightBlock(self: Block, brightness: Brightness): Block {.impl: "blockdef_setLightBlock".} =
  Block.mLightBlock[self.blockId.value] = brightness
  self

proc setExplodeable(self: Block, resistance: float32): Block {.impl: "blockdef_setExplodeable".} =
  self.explosionResistance = resistance * 3.0
  self

proc setDestroyTime(self: Block, destroyTime: float32): Block {.impl: "blockdef_setDestroyTime".} =
  self.destroyTime = destroyTime
  let derived = destroyTime * 5.0'f32
  if derived > self.explosionResistance:
    self.explosionResistance = derived
  self

proc setFriction(self: Block, friction: float32): Block {.impl: "blockdef_setFriction".} =
  self.friction = friction
  self

proc setBlockProperty(self: Block, property: BlockProperty): Block {.impl: "blockdef_setBlockProperty".} =
  self.properties = BlockProperty(int32(self.properties) or int32(property))
  self

proc setTicking(self: Block, ticking: bool) {.impl: "blockdef_setTicking".} =
  Block.mShouldTick[self.blockId.value] = ticking

proc setMapColor(self: Block, color: Color): Block {.impl: "blockdef_setMapColor".} =
  self.mapColor = color
  self

proc addProperty(self: Block, property: BlockProperty): Block {.impl: "blockdef_addProperty".} =
  if (int32(self.properties) and int32(property)) == 0:
    self.properties = BlockProperty(int32(self.properties) or int32(property))
  self

proc addBlockState(self: Block, state: BlockStateBlockStates, numBits: int32): Block {.impl: "blockdef_addBlockState".} =
  self.blockStates[int32(state)].initState(self.bitsUsed, uint32(numBits))
  self

proc resetBitsUsed(self: Block): Block {.impl: "blockdef_resetBitsUsed".} =
  self.bitsUsed = 0
  self

proc setAllowsRunes(self: Block, allowsRunes: bool): Block {.impl: "blockdef_setAllowsRunes".} =
  self.allowsRunes = allowsRunes
  self

proc getAllowsRunes(self: Block): bool {.impl: "blockdef_getAllowsRunes".} =
  self.allowsRunes

proc getVariant(self: Block, aux: int32): int32 {.impl: "blockdef_getVariant".} =
  aux

proc getMappedFace(self: Block, face: int8, aux: int32): int32 {.impl: "blockdef_getMappedFace".} =
  int32(face)

proc getSpawnResourcesAuxValue(self: Block, aux: uint8): uint8 {.impl: "blockdef_getSpawnResourcesAuxValue".} =
  0

proc setVisualShape(self: Block, min: Vec3, max: Vec3) {.impl: "blockdef_setVisualShape".} =
  self.visualShape.set(min, max)

proc setVisualShape(self: Block, shape: AABB) {.impl: "blockdef_setVisualShapeV2".} =
  self.visualShape.set(shape)

proc mayPlaceOn(self: Block, other: Block): bool {.impl: "blockdef_mayPlaceOn".} =
  true

proc mayPlace(self: Block, region: BlockSource, pos: BlockPos): bool {.impl: "blockdef_mayPlace".} =
  if pos.y < 0 or pos.y >= int32(region.maxHeight):
    return false
  if not region.getMaterial(pos).isReplaceable():
    return false
  self.mayPlaceOn(region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)))

proc mayPlace(self: Block, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "blockdef_mayPlaceV2".} =
  self.mayPlace(region, pos)

proc tryToPlace(self: Block, region: BlockSource, pos: BlockPos, aux: uint8): bool {.impl: "blockdef_tryToPlace".} =
  let ok = region.mayPlace(self.blockId, pos, 1, nil, true, nil)
  if ok:
    discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: aux), 3, nil)
  ok

proc breaksFallingBlocks(self: Block, aux: int32): bool {.impl: "blockdef_breaksFallingBlocks".} =
  not Block.mSolid[self.blockId.value]

proc neighborChanged(self: Block, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "blockdef_neighborChanged".} =
  discard

proc getSecondPart(self: Block, region: BlockSource, pos: BlockPos, outPos: var BlockPos): bool {.impl: "blockdef_getSecondPart".} =
  false

proc onGraphicsModeChanged(self: Block, a0: bool, fancy: bool, a2: bool) {.impl: "blockdef_onGraphicsModeChanged".} =
  self.fancy = a0

proc DEPRECATEDcallOnGraphicsModeChanged(T: typedesc[Block], a0: bool, fancy: bool, a2: bool) {.impl: "blockdef_DEPRECATEDcallOnGraphicsModeChanged".} =
  for blk in Block.mOwnedBlocks:
    if blk != nil:
      blk.onGraphicsModeChanged(a0, fancy, a2)

proc checkIsPathable(self: Block, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "blockdef_checkIsPathable".} =
  not self.material.getBlocksMotion()

proc dispense(self: Block, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "blockdef_dispense".} =
  false

proc onPlace(self: Block, region: BlockSource, pos: BlockPos) {.impl: "blockdef_onPlace".} =
  discard

proc onRemove(self: Block, region: BlockSource, pos: BlockPos) {.impl: "blockdef_onRemove".} =
  if not region.getLevel2().isClientSide():
    region.getDimension2().getCircuitSystem()[].removeComponents(pos)

proc onExploded(self: Block, region: BlockSource, pos: BlockPos, entity: Entity) {.impl: "blockdef_onExploded".} =
  discard

proc onStepOn(self: Block, entity: Entity, pos: BlockPos) {.impl: "blockdef_onStepOn".} =
  discard

proc onFallOn(self: Block, region: BlockSource, pos: BlockPos, entity: Entity, fallDistance: float32) {.impl: "blockdef_onFallOn".} =
  entity.causeFallDamage(fallDistance)

proc transformOnFall(self: Block, region: BlockSource, pos: BlockPos, entity: Entity, fallDistance: float32) {.impl: "blockdef_transformOnFall".} =
  discard

proc updateEntityAfterFallOn(self: Block, entity: Entity) {.impl: "blockdef_updateEntityAfterFallOn".} =
  entity.velocity.y = 0

proc onFertilized(self: Block, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "blockdef_onFertilized".} =
  false

proc mayConsumeFertilizer(self: Block, region: BlockSource): bool {.impl: "blockdef_mayConsumeFertilizer".} =
  true

proc getIconYOffset(self: Block): int32 {.impl: "blockdef_getIconYOffset".} =
  0

proc getTypeToSpawn(self: Block, region: BlockSource, category: EntityType, pos: BlockPos): ptr MobSpawnerData {.impl: "blockdef_getTypeToSpawn".} =
  var mobs = region.getMobsAt(category, pos)
  if mobs[].len == 0:
    mobs = region.getBiome(pos).getMobs(category)
  var total = 0'u32
  for m in mobs[]:
    total += cast[uint32](m.weight)
  if mobs[].len == 0:
    return nil
  var r = 0'u32
  if total != 0:
    r = region.getLevel2().getRandom().genrand_int32() mod total
  for i in 0 ..< mobs[].len:
    r -= cast[uint32](mobs[][i].weight)
    if cast[int32](r) < 0:
      return addr mobs[][i]
  nil

proc canBeSilkTouched(self: Block): bool {.impl: "blockdef_canBeSilkTouched".} =
  true

proc getMobToSpawn(self: Block, region: BlockSource, pos: BlockPos): ptr MobSpawnerData {.impl: "blockdef_getMobToSpawn".} =
  if not (region.getBrightness(pos) > 8'f32):
    self.getTypeToSpawn(region, EntityType(0xb00), pos)
  else:
    nil

proc getMobToSpawn(self: Block, region: BlockSource, pos: BlockPos, caps: SortedMap[EntityType, int32], capped: var bool): ptr MobSpawnerData {.impl: "blockdef_getMobToSpawnV2".} =
  if region.getBrightness(pos) > 8'f32:
    return nil
  let mobs = region.getMobsAt(EntityType(0xb00), pos)
  capped = false
  for i in 0 ..< mobs[].len:
    if mobs[][i].unk1c:
      for k, v in caps.pairs:
        if int32(mobs[][i].entityType) == int32(k) and v < 1:
          capped = true
          return addr mobs[][i]
  self.getMobToSpawn(region, pos)

proc isAlphaTested(self: Block): bool {.impl: "blockdef_isAlphaTested".} =
  let layer = int32(self.renderLayer)
  if layer == 6 or layer == 9 or (layer == 5 and self.fancy):
    return true
  layer == 8 and self.fancy

proc isSolidBlockingBlock(self: Block): bool {.impl: "blockdef_isSolidBlockingBlock".} =
  if not self.material.isSolidBlocking():
    return false
  if (int32(self.properties) and 0x200000) == 0:
    return (int32(self.properties) and 0x100000) != 0
  true

proc isInfiniburnBlock(self: Block, aux: int32): bool {.impl: "blockdef_isInfiniburnBlock".} =
  (int32(self.properties) and 0x08000000) != 0

proc isCropBlock(self: Block): bool {.impl: "blockdef_isCropBlock".} =
  false

proc isContainerBlock(self: Block): bool {.impl: "blockdef_isContainerBlock".} =
  false

proc isCraftingBlock(self: Block): bool {.impl: "blockdef_isCraftingBlock".} =
  false

proc isInteractiveBlock(self: Block): bool {.impl: "blockdef_isInteractiveBlock".} =
  false

proc isWaterBlocking(self: Block): bool {.impl: "blockdef_isWaterBlocking".} =
  if not (self.getThickness() > 0'f32):
    if self.material.getBlocksMotion(): true else: self.material.isSolid()
  else:
    false

proc isHurtableBlock(self: Block): bool {.impl: "blockdef_isHurtableBlock".} =
  false

proc isFenceBlock(self: Block): bool {.impl: "blockdef_isFenceBlock".} =
  false

proc isStairBlock(self: Block): bool {.impl: "blockdef_isStairBlock".} =
  false

proc isRailBlock(self: Block): bool {.impl: "blockdef_isRailBlock".} =
  false

proc canHurtAndBreakItem(self: Block): bool {.impl: "blockdef_canHurtAndBreakItem".} =
  not (self.destroyTime <= 0.0)

proc getBlockEntityType(self: Block): BlockEntityType {.impl: "blockdef_getBlockEntityType".} =
  self.blockEntityType

proc hasBlockEntity(self: Block): bool {.impl: "blockdef_hasBlockEntity".} =
  int32(self.blockEntityType) != 0

proc getRenderLayer(self: Block, region: BlockSource, pos: BlockPos): BlockRenderLayer {.impl: "blockdef_getRenderLayer".} =
  self.renderLayer

proc getRenderLayer(self: Block): BlockRenderLayer {.impl: "blockdef_getRenderLayerV2".} =
  self.renderLayer

proc getExtraRenderLayers(self: Block): int32 {.impl: "blockdef_getExtraRenderLayers".} =
  0

proc getThickness(self: Block): float32 {.impl: "blockdef_getThickness".} =
  self.thickness

proc isObstructingChests(self: Block, region: BlockSource, pos: BlockPos): bool {.impl: "blockdef_isObstructingChests".} =
  Block.mSolid[self.blockId.value]

proc getVisualShape(self: Block, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "blockdef_getVisualShape".} =
  self.getVisualShape(region.getData(pos), bufferAABB, false)

proc getVisualShape(self: Block, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "blockdef_getVisualShapeV2".} =
  self.visualShape

proc getCollisionShape(self: Block, outAABB: var AABB, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "blockdef_getCollisionShape".} =
  outAABB = self.getAABB(region, pos, outAABB, 0, false, 0)
  zfNe(outAABB.min.y, outAABB.max.y)

proc calcGroundFriction(self: Block, mob: Mob, pos: BlockPos): float32 {.impl: "blockdef_calcGroundFriction".} =
  self.friction

proc canHaveExtraData(self: Block): bool {.impl: "blockdef_canHaveExtraData".} =
  false

proc hasComparatorSignal(self: Block): bool {.impl: "blockdef_hasComparatorSignal".} =
  false

proc getComparatorSignal(self: Block, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "blockdef_getComparatorSignal".} =
  Redstone.SIGNAL_NONE

proc shouldStopFalling(self: Block, entity: Entity): bool {.impl: "blockdef_shouldStopFalling".} =
  entity.onGround

proc getProperties(self: Block): BlockProperty {.impl: "blockdef_getProperties".} =
  self.properties

proc getShadeBrightness(self: Block): float32 {.impl: "blockdef_getShadeBrightness".} =
  if Block.mSolid[self.blockId.value]:
    0.2'f32
  elif (int32(self.properties) and 0x20) != 0:
    0.2'f32
  else:
    1'f32

proc getLightEmission(T: typedesc[Block], id: BlockID): Brightness {.impl: "blockdef_getLightEmission".} =
  Block.mLightEmission[id.value]

proc lookupByName(T: typedesc[Block], name: string, caseInsensitive: bool): Block {.impl: "blockdef_lookupByName".} =
  if name.len == 0:
    return nil
  var s = if caseInsensitive: Util.toLower(name) else: name
  let colon = s.find(':')
  if colon != -1:
    s = s[colon + 1 .. ^1]
  let found = Block.mBlockLookupMap.getOrDefault(s)
  if found != nil:
    return found
  if s.find("tile.") == -1:
    s = "tile." & s
    return Block.mBlockLookupMap.getOrDefault(s)
  nil

proc getDebugText(self: Block, outText: var seq[string]) {.impl: "blockdef_getDebugText".} =
  outText.add "Debug Block[ " & self.descriptionId & " ]"
  outText.add "Block ID: " & Util.toString(float32(self.blockId.value))

proc canGrowChorus(self: Block): bool {.impl: "blockdef_canGrowChorus".} =
  self.blockId.value == Block.mEndStone.blockId.value or
    self.blockId.value == Block.mChorusPlantBlock.blockId.value

proc getParticleQuantityScalar(self: Block): float32 {.impl: "blockdef_getParticleQuantityScalar".} =
  self.particleQuantityScalar

proc getPlacementFacingAll(T: typedesc[Block], entity: Entity, pos: BlockPos, yRotOffset: float32): int8 {.impl: "blockdef_getPlacementFacingAll".} =
  let p = entity.getPos()
  if absw(ftoi(p.x) -% pos.x) < 2 and absw(ftoi(p.z) -% pos.z) < 2:
    let fy = float32(pos.y)
    if not (fy >= entity.aabb.min.y):
      return 1
    if entity.aabb.max.y < fy:
      return 0
  const faces = [2'i8, 5, 3, 4]
  let f = (entity.getRotation().y - yRotOffset) * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  faces[(i -% int32(f < float32(i))) and 3]

proc getPlacementFacingAllExceptAxisY(T: typedesc[Block], entity: Entity, pos: BlockPos, yRotOffset: float32): int8 {.impl: "blockdef_getPlacementFacingAllExceptAxisY".} =
  const faces = [2'i8, 5, 3, 4]
  let f = (entity.getRotation().y - yRotOffset) * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  faces[(i -% int32(f < float32(i))) and 3]
