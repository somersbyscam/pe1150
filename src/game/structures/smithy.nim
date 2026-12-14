import api, structurestypes
proc createPiece(T: typedesc[Smithy], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "smithy_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, 0, 0, 0, 10, 6, 7, direction)
  if StructurePiece.findCollisionPiece(pieces, r1) == nil:
    let r2 = Smithy()
    r2.boundingBox = BoundingBox()
    r2.orientation = 255
    r2.genDepth = genDepth
    r2.horizPos = -1
    r2.isDesert = false
    r2.isSavannah = false
    r2.isTaiga = false
    r2.isAbandoned = false
    r2.villagerCount = 0
    r2.selector = nil
    if start != nil:
      r2.isDesert = start.isDesert
      r2.isSavannah = start.isSavannah
      r2.isTaiga = start.isTaiga
      r2.isAbandoned = start.isAbandoned
      if start.isAbandoned:
        r2.selector = VillagePiece.mossyStoneSelector
    r2.orientation = direction
    r2.boundingBox = r1
    r2.hasMadeChest = false
    result = r2
  else:
    result = nil

proc construct(self: Smithy) {.impl: "smithy_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.horizPos = -1
  self.isDesert = false
  self.isSavannah = false
  self.isTaiga = false
  self.isAbandoned = false
  self.villagerCount = 0
  self.selector = nil

proc construct(self: Smithy, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "smithy_constructV2".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = genDepth
  self.horizPos = -1
  self.isDesert = false
  self.isSavannah = false
  self.isTaiga = false
  self.isAbandoned = false
  self.villagerCount = 0
  self.selector = nil
  if start != nil:
    self.isDesert = start.isDesert
    self.isSavannah = start.isSavannah
    self.isTaiga = start.isTaiga
    self.isAbandoned = start.isAbandoned
    if start.isAbandoned:
      self.selector = VillagePiece.mossyStoneSelector
  self.orientation = direction
  self.boundingBox = box
  self.hasMadeChest = false

proc postProcess(self: Smithy, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "smithy_postProcess".} =
  if not self.villageGround(region, box, 5):
    return true
  self.generateBox(region, box, 0, 1, 0, 9, 4, 6, airBlock, airBlock, false)
  var local: Random
  local.setSeed(random.seed)
  self.generateBoxPieces(region, box, 0, 0, 0, 9, 0, 6, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 4, 0, 9, 4, 6, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBox(region, box, 0, 5, 0, 9, 5, 6, makeFullBlock(bid(mStoneSlab), 0), makeFullBlock(bid(mStoneSlab), 0), false)
  self.generateBox(region, box, 1, 5, 1, 8, 5, 5, airBlock, airBlock, false)
  self.generateBox(region, box, 1, 1, 0, 2, 3, 0, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 0, 1, 0, 0, 4, 0, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 3, 1, 0, 3, 4, 0, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 0, 1, 6, 0, 4, 6, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 3, 3, 1, box)
  self.generateBox(region, box, 3, 1, 2, 3, 3, 2, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 4, 1, 3, 5, 3, 3, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 0, 1, 1, 0, 3, 5, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 1, 6, 5, 3, 6, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 5, 1, 0, 5, 3, 0, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
  self.generateBox(region, box, 9, 1, 0, 9, 3, 0, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 2, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 2, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 2, 1, 4, box)
  let r1 = WoolCarpetBlock.getBlockDataForItemAuxValue(3)
  self.placeBlock(region, makeFullBlock(bid(mWoolCarpet), lo8(r1)), 2, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 1, 1, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(self.getOrientationData(Block.mOakStairs, 3))), 2, 1, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(self.getOrientationData(Block.mOakStairs, 1))), 1, 1, 4, box)
  if not self.hasMadeChest:
    let r2 = self.getWorldY(1)
    let r3 = self.getWorldX(5, 5)
    let r4 = self.getWorldZ(5, 5)
    if box.x0 <= r3:
      if box.x1 >= r3:
        if box.z0 <= r4:
          if box.z1 >= r4:
            if box.y0 <= r2:
              if box.y1 >= r2:
                self.hasMadeChest = true
                discard self.createChest(region, box, random, 5, 1, 5, 1, "loot_tables/chests/village_blacksmith.json")
  if self.getBlock(region, 6, 0, -1, box).value == 0:
    if self.getBlock(region, 6, -1, -1, box).value != 0:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 6, 0, -1, box)
  if self.getBlock(region, 7, 0, -1, box).value == 0:
    if self.getBlock(region, 7, -1, -1, box).value != 0:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 7, 0, -1, box)
  if self.getBlock(region, 8, 0, -1, box).value == 0:
    if self.getBlock(region, 8, -1, -1, box).value != 0:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 8, 0, -1, box)
  for i in 0'i32 .. 6'i32:
    for j in 0'i32 .. 9'i32:
      self.generateAirColumnUp(region, j, 6, i, box)
      self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), j, -1, i, box)
  self.generateBoxPieces(region, box, 6, 1, 4, 9, 4, 6, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), 9, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mIronFence), 0), 9, 2, 4, box)
  self.generateBox(region, box, 7, 2, 4, 8, 2, 5, airBlock, airBlock, false)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 6, 1, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mFurnace), lo8(Direction.DIRECTION_FACING[int32(Direction.DIRECTION_OPPOSITE[self.orientation])])), 6, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mFurnace), lo8(Direction.DIRECTION_FACING[int32(Direction.DIRECTION_OPPOSITE[self.orientation])])), 6, 3, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mDoubleStoneSlab), 0), 8, 1, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStillLava), 0), 7, 1, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mStillLava), 0), 8, 1, 5, box)
  return true

proc postProcessMobsAt(self: Smithy, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "smithy_postProcessMobsAt".} =
  self.spawnVillagers(region, box, 7, 1, 1, 1)

proc addAdditionalSaveData(self: Smithy, tag: CompoundTag) {.impl: "smithy_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("Chest", self.hasMadeChest)

proc readAdditionalSaveData(self: Smithy, tag: CompoundTag) {.impl: "smithy_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)
  self.hasMadeChest = tag.getBoolean("Chest")

proc getVillagerProfession(self: Smithy, index: int32): int32 {.impl: "smithy_getVillagerProfession".} =
  3

proc destruct(self: Smithy) {.impl: "smithy_destruct".} =
  discard

proc getType(self: Smithy): StructurePieceType {.impl: "smithy_getType".} =
  sptSmithy
