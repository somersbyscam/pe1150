import api, structurestypes

proc createPiece(T: typedesc[SmallTemple], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "smalltemple_createPiece".} =
  let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 5, 12, 9, direction)
  if StructurePiece.findCollisionPiece(pieces, box) == nil:
    return newSmallTemple(start, genDepth, random, box, direction)
  nil

proc construct(self: SmallTemple) {.impl: "smalltemple_construct".} =
  construct(VillagePiece(self))

proc construct(self: SmallTemple, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "smalltemple_constructV2".} =
  construct(VillagePiece(self), start, genDepth)
  self.orientation = direction
  self.boundingBox = box

proc postProcess(self: SmallTemple, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "smalltemple_postProcess".} =
  if not self.villageGround(region, box, 11):
    return true
  self.generateBox(region, box, 1, 1, 1, 3, 3, 7, airBlock, airBlock, false)
  self.generateBox(region, box, 1, 5, 1, 3, 9, 3, airBlock, airBlock, false)
  var local: Random
  local.setSeed(random.seed)
  self.generateBoxPieces(region, box, 1, 0, 0, 3, 0, 8, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 1, 0, 3, 10, 0, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 1, 1, 0, 10, 3, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 4, 1, 1, 4, 10, 3, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 0, 4, 0, 4, 7, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 4, 0, 4, 4, 4, 7, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 1, 8, 3, 4, 8, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 5, 4, 3, 10, 4, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 5, 5, 3, 5, 7, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 9, 0, 4, 9, 4, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 0, 4, 0, 4, 4, 4, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 0, 11, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 4, 11, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 2, 11, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 2, 11, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 1, 1, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 1, 1, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 2, 1, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 3, 1, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), local, self.selector, 3, 1, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 1, 1, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 2, 1, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 3, 1, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 1))), 1, 2, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 0))), 3, 2, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 3, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 3, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 6, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 7, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 6, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 7, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 6, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 7, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 6, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 7, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 3, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 4, 3, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 3, 8, box)
  if not self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(2))), 2, 4, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(1))), 1, 4, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(3))), 3, 4, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(0))), 2, 4, 5, box)
  let r1 = self.getOrientationData(Block.mLadder, 4)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 1, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 3, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 4, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 5, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 6, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 7, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 8, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 3, 9, 3, box)
  self.placeBlock(region, FullBlock.AIR, 2, 1, 0, box)
  self.placeBlock(region, FullBlock.AIR, 2, 2, 0, box)
  if not self.isAbandoned:
    self.createDoor(region, box, random, 2, 1, 0, int32(lo8(self.getOrientationData(Block.mWoodenDoor, 1))))
  if self.getBlock(region, 2, 0, -1, box).value == 0:
    if self.getBlock(region, 2, -1, -1, box).value != 0:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 2, 0, -1, box)
  for i in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, 0, 12, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 0, -1, i, box)
    self.generateAirColumnUp(region, 1, 12, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 1, -1, i, box)
    self.generateAirColumnUp(region, 2, 12, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 2, -1, i, box)
    self.generateAirColumnUp(region, 3, 12, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 3, -1, i, box)
    self.generateAirColumnUp(region, 4, 12, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 4, -1, i, box)
  return true

proc postProcessMobsAt(self: SmallTemple, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "smalltemple_postProcessMobsAt".} =
  self.spawnVillagers(region, box, 2, 1, 2, 1)

proc addAdditionalSaveData(self: SmallTemple, tag: CompoundTag) {.impl: "smalltemple_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)

proc readAdditionalSaveData(self: SmallTemple, tag: CompoundTag) {.impl: "smalltemple_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)

proc getVillagerProfession(self: SmallTemple, index: int32): int32 {.impl: "smalltemple_getVillagerProfession".} =
  2

proc destruct(self: SmallTemple) {.impl: "smalltemple_destruct".} =
  discard

proc getType(self: SmallTemple): StructurePieceType {.impl: "smalltemple_getType".} =
  sptSmallTemple
