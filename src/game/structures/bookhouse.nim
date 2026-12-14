import api, structurestypes

proc createPiece(T: typedesc[BookHouse], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "bookhouse_createPiece".} =
  let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 9, 9, 6, direction)
  if StructurePiece.findCollisionPiece(pieces, box) == nil:
    return newBookHouse(start, genDepth, random, box, direction)
  nil

proc construct(self: BookHouse) {.impl: "bookhouse_construct".} =
  construct(VillagePiece(self))

proc construct(self: BookHouse, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "bookhouse_constructV2".} =
  construct(VillagePiece(self), start, genDepth)
  self.orientation = direction
  self.boundingBox = box

proc postProcess(self: BookHouse, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "bookhouse_postProcess".} =
  if not self.villageGround(region, box, 8):
    return true
  self.generateBox(region, box, 1, 1, 1, 7, 5, 4, airBlock, airBlock, false)
  var local: Random
  local.setSeed(random.seed)
  self.generateBoxPieces(region, box, 0, 0, 0, 8, 0, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 5, 0, 8, 5, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 6, 1, 8, 6, 4, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 7, 2, 8, 7, 3, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  let r1 = self.getOrientationData(Block.mOakStairs, 3)
  let r2 = self.getOrientationData(Block.mOakStairs, 2)
  for i in 0'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), i, 5, -1, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), i, 5, 6, box)
  for j in 0'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), j, 6, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), j, 6, 5, box)
  for k in 0'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), k, 7, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), k, 7, 4, box)
  for m in 0'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), m, 8, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), m, 8, 3, box)
  if self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), 4, 4, -1, box)
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), 2, 4, 6, box)
  self.generateBoxPieces(region, box, 0, 1, 0, 0, 1, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 1, 5, 8, 1, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 8, 1, 0, 8, 1, 4, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 2, 1, 0, 7, 1, 0, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 2, 0, 0, 4, 0, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 2, 5, 0, 4, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 8, 2, 5, 8, 4, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 8, 2, 0, 8, 4, 0, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBox(region, box, 0, 2, 1, 0, 4, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 2, 5, 7, 4, 5, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 8, 2, 1, 8, 4, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 2, 0, 7, 4, 0, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 5, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 6, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 3, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 5, 3, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 6, 3, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 3, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 3, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 3, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 3, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 3, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 5, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 6, 2, 5, box)
  self.generateBox(region, box, 1, 4, 1, 7, 4, 1, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 4, 4, 7, 4, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 3, 4, 7, 3, 4, makeFullBlock(bid(mBookshelf), 0), makeFullBlock(bid(mBookshelf), 0), false)
  if self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), 1, 4, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), 7, 4, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 7, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(self.getOrientationData(Block.mOakStairs, 0))), 7, 1, 3, box)
  let r3 = self.getOrientationData(Block.mOakStairs, 3)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r3)), 6, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r3)), 5, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r3)), 4, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r3)), 3, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 6, 1, 3, box)
  let r4 = WoolCarpetBlock.getBlockDataForItemAuxValue(3)
  self.placeBlock(region, makeFullBlock(bid(mWoolCarpet), lo8(r4)), 6, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 1, 3, box)
  let r5 = WoolCarpetBlock.getBlockDataForItemAuxValue(3)
  self.placeBlock(region, makeFullBlock(bid(mWoolCarpet), lo8(r5)), 4, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mWorkBench), 0), 7, 1, 1, box)
  self.placeBlock(region, FullBlock.AIR, 1, 1, 0, box)
  self.placeBlock(region, FullBlock.AIR, 1, 2, 0, box)
  if not self.isAbandoned:
    self.createDoor(region, box, random, 1, 1, 0, int32(lo8(self.getOrientationData(Block.mWoodenDoor, 1))))
  if self.getBlock(region, 1, 0, -1, box).value == 0:
    if self.getBlock(region, 1, -1, -1, box).value != 0:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 1, 0, -1, box)
  for n in 0'i32 .. 5'i32:
    for p in 0'i32 .. 8'i32:
      self.generateAirColumnUp(region, p, 9, n, box)
      self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), p, -1, n, box)
  return true

proc postProcessMobsAt(self: BookHouse, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "bookhouse_postProcessMobsAt".} =
  self.spawnVillagers(region, box, 2, 1, 2, 1)

proc addAdditionalSaveData(self: BookHouse, tag: CompoundTag) {.impl: "bookhouse_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)

proc readAdditionalSaveData(self: BookHouse, tag: CompoundTag) {.impl: "bookhouse_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)

proc getVillagerProfession(self: BookHouse, index: int32): int32 {.impl: "bookhouse_getVillagerProfession".} =
  1

proc destruct(self: BookHouse) {.impl: "bookhouse_destruct".} =
  discard

proc getType(self: BookHouse): StructurePieceType {.impl: "bookhouse_getType".} =
  sptBookHouse
