import api, structurestypes
proc createPiece(T: typedesc[PigHouse], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "pighouse_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, 0, 0, 0, 9, 7, 11, direction)
  if StructurePiece.findCollisionPiece(pieces, r1) == nil:
    let r2 = PigHouse()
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
    result = r2
  else:
    result = nil

proc construct(self: PigHouse) {.impl: "pighouse_construct".} =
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

proc construct(self: PigHouse, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "pighouse_constructV2".} =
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

proc postProcess(self: PigHouse, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "pighouse_postProcess".} =
  if not self.villageGround(region, box, 6):
    return true
  self.generateBox(region, box, 1, 1, 1, 7, 4, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 2, 1, 6, 8, 4, 10, airBlock, airBlock, false)
  var local: Random
  local.setSeed(random.seed)
  self.generateBox(region, box, 2, 0, 6, 8, 0, 10, makeFullBlock(bid(mDirt), 0), makeFullBlock(bid(mDirt), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 6, 0, 6, box)
  self.generateBox(region, box, 2, 1, 6, 2, 1, 10, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
  self.generateBox(region, box, 8, 1, 6, 8, 1, 10, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
  self.generateBox(region, box, 3, 1, 10, 7, 1, 10, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
  self.generateBox(region, box, 1, 0, 1, 7, 0, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBoxPieces(region, box, 0, 0, 0, 0, 3, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 8, 0, 0, 8, 3, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 0, 0, 7, 1, 0, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 0, 5, 7, 1, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBox(region, box, 1, 2, 0, 7, 3, 0, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 2, 5, 7, 3, 5, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 0, 4, 1, 8, 4, 1, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 0, 4, 4, 8, 4, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 0, 5, 2, 8, 5, 3, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 0, 4, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 0, 4, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 8, 4, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 8, 4, 3, box)
  let r1 = self.getOrientationData(Block.mOakStairs, 3)
  let r2 = self.getOrientationData(Block.mOakStairs, 2)
  for i in 0'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), i, 3, -1, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), i, 3, 6, box)
  for j in 0'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), j, 4, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), j, 4, 5, box)
  for k in 0'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), k, 5, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), k, 5, 4, box)
  for m in 0'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), m, 6, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), m, 6, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 0, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 0, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 8, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 8, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 3, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 5, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 6, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 2, 1, 3, box)
  let r3 = WoolCarpetBlock.getBlockDataForItemAuxValue(3)
  self.placeBlock(region, makeFullBlock(bid(mWoolCarpet), lo8(r3)), 2, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 1, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(self.getOrientationData(Block.mOakStairs, 3))), 2, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(self.getOrientationData(Block.mOakStairs, 1))), 1, 1, 3, box)
  self.generateBox(region, box, 5, 0, 1, 7, 0, 3, makeFullBlock(bid(mDoubleStoneSlab), 0), makeFullBlock(bid(mDoubleStoneSlab), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mDoubleStoneSlab), 0), 6, 1, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mDoubleStoneSlab), 0), 6, 1, 2, box)
  self.placeBlock(region, FullBlock.AIR, 2, 1, 0, box)
  self.placeBlock(region, FullBlock.AIR, 2, 2, 0, box)
  if not self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(0))), 2, 3, 1, box)
    self.createDoor(region, box, random, 2, 1, 0, int32(lo8(self.getOrientationData(Block.mWoodenDoor, 1))))
  if self.getBlock(region, 2, 0, -1, box).value == 0:
    if self.getBlock(region, 2, -1, -1, box).value != 0:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 2, 0, -1, box)
  self.placeBlock(region, FullBlock.AIR, 6, 1, 5, box)
  self.placeBlock(region, FullBlock.AIR, 6, 2, 5, box)
  if not self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(2))), 6, 3, 4, box)
    self.createDoor(region, box, random, 6, 1, 5, int32(lo8(self.getOrientationData(Block.mWoodenDoor, 1))))
  for n in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, n, 7, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), n, -1, 0, box)
  for p in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, p, 7, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), p, -1, 1, box)
  for q in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, q, 7, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), q, -1, 2, box)
  for v7 in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, v7, 7, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), v7, -1, 3, box)
  for v8 in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, v8, 7, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), v8, -1, 4, box)
  return true

proc postProcessMobsAt(self: PigHouse, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "pighouse_postProcessMobsAt".} =
  self.spawnVillagers(region, box, 4, 1, 2, 2)

proc addAdditionalSaveData(self: PigHouse, tag: CompoundTag) {.impl: "pighouse_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)

proc readAdditionalSaveData(self: PigHouse, tag: CompoundTag) {.impl: "pighouse_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)

proc getVillagerProfession(self: PigHouse, index: int32): int32 {.impl: "pighouse_getVillagerProfession".} =
  if index == 0: 4 else: 0

proc destruct(self: PigHouse) {.impl: "pighouse_destruct".} =
  discard

proc getType(self: PigHouse): StructurePieceType {.impl: "pighouse_getType".} =
  sptPigHouse
