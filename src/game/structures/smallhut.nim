import api, structurestypes

proc createPiece(T: typedesc[SmallHut], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "smallhut_createPiece".} =
  let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 4, 6, 5, direction)
  if StructurePiece.findCollisionPiece(pieces, box) == nil:
    return newSmallHut(start, genDepth, random, box, direction)
  nil

proc construct(self: SmallHut) {.impl: "smallhut_construct".} =
  construct(VillagePiece(self))

proc construct(self: SmallHut, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "smallhut_constructV2".} =
  construct(VillagePiece(self), start, genDepth)
  self.orientation = direction
  self.boundingBox = box
  self.isTall = ((random.genrand_int32() shr 27) and 1) != 0
  self.tablePosition = int32(random.genrand_int32() mod 3'u32)

proc postProcess(self: SmallHut, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "smallhut_postProcess".} =
  if not self.villageGround(region, box, 5):
    return true
  self.generateBox(region, box, 1, 1, 1, 3, 5, 4, airBlock, airBlock, false)
  var local: Random
  local.setSeed(random.seed)
  self.generateBoxPieces(region, box, 0, 0, 0, 3, 0, 4, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBox(region, box, 1, 0, 1, 2, 0, 3, makeFullBlock(bid(mDirt), 0), makeFullBlock(bid(mDirt), 0), false)
  if not self.isTall:
    self.generateBox(region, box, 1, 5, 1, 2, 5, 3, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
    if self.isAbandoned:
      let r1 = random.genrand_int32()
      let r2 = random.genrand_int32()
      self.placeBlock(region, makeFullBlock(bid(mWeb), 0), cast[int32]((2'u32 - ((r1 shr 27) and 1'u32))), 4, cast[int32]((((r2 shr 26) and 2'u32) xor 3'u32)), box)
  else:
    self.generateBox(region, box, 1, 4, 1, 2, 4, 3, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
    if self.isAbandoned:
      let r3 = random.genrand_int32()
      let r4 = random.genrand_int32()
      self.placeBlock(region, makeFullBlock(bid(mWeb), 0), cast[int32]((2'u32 - ((r3 shr 27) and 1'u32))), 3, cast[int32]((((r4 shr 26) and 2'u32) xor 3'u32)), box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 1, 4, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 2, 4, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 1, 4, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 2, 4, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 0, 4, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 0, 4, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 0, 4, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 3, 4, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 3, 4, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 3, 4, 3, box)
  self.generateBox(region, box, 0, 1, 0, 0, 3, 0, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 3, 1, 0, 3, 3, 0, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 0, 1, 4, 0, 3, 4, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 3, 1, 4, 3, 3, 4, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 0, 1, 1, 0, 3, 3, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 3, 1, 1, 3, 3, 3, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 1, 0, 2, 3, 0, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 1, 4, 2, 3, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 3, 2, 2, box)
  if self.tablePosition > 0:
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), self.tablePosition, 1, 3, box)
    let r5 = WoolCarpetBlock.getBlockDataForItemAuxValue(3)
    self.placeBlock(region, makeFullBlock(bid(mWoolCarpet), lo8(r5)), self.tablePosition, 2, 3, box)
  self.placeBlock(region, FullBlock.AIR, 1, 1, 0, box)
  self.placeBlock(region, FullBlock.AIR, 1, 2, 0, box)
  if not self.isAbandoned:
    self.createDoor(region, box, random, 1, 1, 0, int32(lo8(self.getOrientationData(Block.mWoodenDoor, 1))))
  if self.getBlock(region, 1, 0, -1, box).value == 0:
    if self.getBlock(region, 1, -1, -1, box).value != 0:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 1, 0, -1, box)
  for i in 0'i32 .. 4'i32:
    self.generateAirColumnUp(region, 0, 6, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 0, -1, i, box)
    self.generateAirColumnUp(region, 1, 6, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 1, -1, i, box)
    self.generateAirColumnUp(region, 2, 6, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 2, -1, i, box)
    self.generateAirColumnUp(region, 3, 6, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), 3, -1, i, box)
  return true

proc postProcessMobsAt(self: SmallHut, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "smallhut_postProcessMobsAt".} =
  self.spawnVillagers(region, box, 1, 1, 2, 1)

proc addAdditionalSaveData(self: SmallHut, tag: CompoundTag) {.impl: "smallhut_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)
  tag.putInt("T", self.tablePosition)
  tag.putBoolean("C", self.isTall)

proc readAdditionalSaveData(self: SmallHut, tag: CompoundTag) {.impl: "smallhut_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)
  self.tablePosition = tag.getInt("T")
  self.isTall = tag.getBoolean("C")

proc destruct(self: SmallHut) {.impl: "smallhut_destruct".} =
  discard

proc getType(self: SmallHut): StructurePieceType {.impl: "smallhut_getType".} =
  sptSmallHut
