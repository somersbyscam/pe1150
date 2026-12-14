import api, structurestypes

proc createPiece(T: typedesc[SimpleHouse], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "simplehouse_createPiece".} =
  let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 5, 6, 5, direction)
  if StructurePiece.findCollisionPiece(pieces, box) == nil:
    return newSimpleHouse(start, genDepth, random, box, direction)
  nil

proc construct(self: SimpleHouse) {.impl: "simplehouse_construct".} =
  construct(VillagePiece(self))
  self.hasTerrace = false

proc construct(self: SimpleHouse, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "simplehouse_constructV2".} =
  construct(VillagePiece(self), start, genDepth)
  self.orientation = direction
  self.boundingBox = box
  self.hasTerrace = ((random.genrand_int32() shr 27) and 1) != 0

proc postProcess(self: SimpleHouse, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "simplehouse_postProcess".} =
  if not self.villageGround(region, box, 5):
    return true
  var local: Random
  local.setSeed(random.seed)
  self.generateBoxPieces(region, box, 0, 0, 0, 4, 0, 4, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBox(region, box, 0, 4, 0, 4, 4, 4, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 1, 4, 1, 3, 4, 3, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 0, 1, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 0, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 0, 3, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 4, 1, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 4, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 4, 3, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 0, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 0, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 0, 3, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 4, 1, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 4, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 4, 3, 4, box)
  self.generateBox(region, box, 0, 1, 1, 0, 3, 3, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 4, 1, 1, 4, 3, 3, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 1, 4, 3, 3, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 1, 1, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 1, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 1, 3, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 2, 3, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 3, 3, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 3, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 3, 1, 0, box)
  if self.getBlock(region, 2, 0, -1, box).value == 0 and self.getBlock(region, 2, -1, -1, box).value != 0:
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uint8(self.getOrientationData(asBlock(Block.mStoneStairs), 3))), 2, 0, -1, box)
  self.generateBox(region, box, 1, 1, 1, 3, 3, 3, airBlock, airBlock, false)
  if self.isAbandoned:
    let r1 = random.genrand_int32()
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), int32(r1 and 1) + 1, 3, 3, box)
    let r2 = random.genrand_int32()
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), 1, 3, int32(r2 and 1) + 1, box)
  if self.hasTerrace:
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 0, 5, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 5, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 2, 5, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 3, 5, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 5, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 0, 5, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 5, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 2, 5, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 3, 5, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 5, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 5, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 5, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 5, 3, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 0, 5, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 0, 5, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 0, 5, 3, box)
    if self.hasTerrace:
      self.placeBlock(region, makeFullBlock(bid(mLadder), uint8(self.getOrientationData(asBlock(Block.mLadder), 3))), 3, 1, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mLadder), uint8(self.getOrientationData(asBlock(Block.mLadder), 3))), 3, 2, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mLadder), uint8(self.getOrientationData(asBlock(Block.mLadder), 3))), 3, 3, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mLadder), uint8(self.getOrientationData(asBlock(Block.mLadder), 3))), 3, 4, 3, box)
  if not self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mTorch), uint8(self.getTorchData(0))), 2, 3, 1, box)
  for z in 0'i32 .. 4'i32:
    for x in 0'i32 .. 4'i32:
      self.generateAirColumnUp(region, x, 6, z, box)
      self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), x, -1, z, box)
  true

proc postProcessMobsAt(self: SimpleHouse, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "simplehouse_postProcessMobsAt".} =
  self.spawnVillagers(region, box, 1, 1, 2, 1)

proc addAdditionalSaveData(self: SimpleHouse, tag: CompoundTag) {.impl: "simplehouse_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("Terrace", self.hasTerrace)

proc readAdditionalSaveData(self: SimpleHouse, tag: CompoundTag) {.impl: "simplehouse_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)
  self.hasTerrace = tag.getBoolean("Terrace")

proc destruct(self: SimpleHouse) {.impl: "simplehouse_destruct".} =
  discard

proc getType(self: SimpleHouse): StructurePieceType {.impl: "simplehouse_getType".} =
  sptSimpleHouse
