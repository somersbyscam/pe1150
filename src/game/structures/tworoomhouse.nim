import api, structurestypes
proc createPiece(T: typedesc[TwoRoomHouse], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "tworoomhouse_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, 0, 0, 0, 9, 7, 12, direction)
  if StructurePiece.findCollisionPiece(pieces, r1) == nil:
    let r2 = TwoRoomHouse()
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
    r2.unk34 = false
    r2.orientation = direction
    r2.boundingBox = r1
    result = r2
  else:
    result = nil

proc construct(self: TwoRoomHouse) {.impl: "tworoomhouse_construct".} =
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
  self.unk34 = false

proc construct(self: TwoRoomHouse, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "tworoomhouse_constructV2".} =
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
  self.unk34 = false
  self.orientation = direction
  self.boundingBox = box

proc postProcess(self: TwoRoomHouse, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "tworoomhouse_postProcess".} =
  if not self.villageGround(region, box, 6):
    return true
  var local: Random
  local.setSeed(random.seed)
  self.generateBox(region, box, 1, 1, 1, 7, 4, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 2, 1, 6, 8, 4, 10, airBlock, airBlock, false)
  self.generateBox(region, box, 2, 0, 5, 8, 0, 10, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 0, 1, 7, 0, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBoxPieces(region, box, 0, 0, 0, 0, 3, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 8, 0, 0, 8, 3, 10, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 0, 0, 7, 2, 0, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 1, 0, 5, 2, 1, 5, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 2, 0, 6, 2, 3, 10, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBoxPieces(region, box, 3, 0, 10, 7, 3, 10, false, makeFullBlock(bid(mCobblestone), 0), local, self.selector)
  self.generateBox(region, box, 1, 2, 0, 7, 3, 0, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 1, 2, 5, 2, 3, 5, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 0, 4, 1, 8, 4, 1, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 0, 4, 4, 3, 4, 4, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 0, 5, 2, 8, 5, 3, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 0, 4, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 0, 4, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 8, 4, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 8, 4, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 8, 4, 4, box)
  let r1 = self.getOrientationData(Block.mOakStairs, 3)
  let r2 = self.getOrientationData(Block.mOakStairs, 2)
  for i in -1'i32 .. 2'i32:
    if i < 0:
      for j in 0'i32 .. 8'i32:
        self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), j, (i + 4), i, box)
        if j <= 1:
          if lo8((int32(i > 1) or int32(j != 5))) != 0:
            self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), j, (i + 4), (5 - i), box)
    else:
      for k in 0'i32 .. 8'i32:
        self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r1)), k, (i + 4), i, box)
        if lo8((int32(k < 4) or int32(i > 0))) == 1:
          if lo8((int32(i > 1) or int32(k != 5))) != 0:
            self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r2)), k, (i + 4), (5 - i), box)
  self.generateBox(region, box, 3, 4, 5, 3, 4, 10, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 7, 4, 2, 7, 4, 10, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 4, 5, 4, 4, 5, 10, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 6, 5, 4, 6, 5, 10, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  self.generateBox(region, box, 5, 6, 3, 5, 6, 10, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
  let r3 = self.getOrientationData(Block.mOakStairs, 0)
  if self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), 5, 5, 3, box)
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), 5, 5, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mWeb), 0), 5, 5, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 4, 6, 3, box)
  for m in 4'i32 .. 10'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r3)), 4, 6, m, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 3, 5, 4, box)
  for n in 5'i32 .. 10'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r3)), 3, 5, n, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 2, 4, 5, box)
  for p in 6'i32 .. 10'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r3)), 2, 4, p, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 1, 3, 6, box)
  for q in 7'i32 .. 10'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r3)), 1, 3, q, box)
  let r4 = self.getOrientationData(Block.mOakStairs, 1)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 6, 6, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 7, 5, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r4)), 6, 6, 4, box)
  var v8 = 6'i32
  for v7 in 6'i32 .. 8'i32:
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r4)), v7, v8, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r4)), v7, v8, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r4)), v7, v8, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r4)), v7, v8, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r4)), v7, v8, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mOakStairs), lo8(r4)), v7, v8, 10, box)
    dec v8
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 0, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 0, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 0, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 4, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 5, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 6, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 8, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 2, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 8, 2, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 8, 2, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 8, 2, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 2, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 8, 2, 8, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 8, 2, 9, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 2, 2, 6, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 2, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 2, 2, 8, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 2, 2, 9, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 4, 4, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mGlassPane), 0), 5, 4, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mLog), 0), 6, 4, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 5, 5, 10, box)
  self.placeBlock(region, FullBlock.AIR, 2, 1, 0, box)
  self.placeBlock(region, FullBlock.AIR, 2, 2, 0, box)
  if not self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(0))), 2, 3, 1, box)
    self.createDoor(region, box, random, 2, 1, 0, int32(lo8(self.getOrientationData(Block.mWoodenDoor, 1))))
  self.generateBox(region, box, 1, 0, -1, 3, 2, -1, airBlock, airBlock, false)
  if self.getBlock(region, 2, 0, -1, box).value == 0:
    if self.getBlock(region, 2, -1, -1, box).value != 0:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(self.getOrientationData(Block.mStoneStairs, 3))), 2, 0, -1, box)
  for v9 in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, v9, 7, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), v9, -1, 0, box)
  for v10 in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, v10, 7, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), v10, -1, 1, box)
  for v11 in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, v11, 7, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), v11, -1, 2, box)
  for v12 in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, v12, 7, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), v12, -1, 3, box)
  for v13 in 0'i32 .. 8'i32:
    self.generateAirColumnUp(region, v13, 7, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), v13, -1, 4, box)
  for v14 in 5'i32 .. 10'i32:
    for v15 in 2'i32 .. 8'i32:
      self.generateAirColumnUp(region, v15, 7, v14, box)
      self.fillColumnDown(region, makeFullBlock(bid(mCobblestone), 0), v15, -1, v14, box)
  let r5 = region.getBiome(BlockPos(x: (ashr(cast[int32](((cast[uint32](((1 - box.x0) + box.x1)) shr 31) + cast[uint32](((1 - box.x0) + box.x1)))), 1) + box.x0), y: (ashr(cast[int32](((cast[uint32](((1 - box.y0) + box.y1)) shr 31) + cast[uint32](((1 - box.y0) + box.y1)))), 1) + box.y0), z: (ashr(cast[int32](((cast[uint32](((1 - box.z0) + box.z1)) shr 31) + cast[uint32](((1 - box.z0) + box.z1)))), 1) + box.z0)))
  if r5.isSnowCovered():
    if not self.unk34:
      let r6 = self.getWorldY(1)
      let r7 = self.getWorldX(5, 9)
      let r8 = self.getWorldZ(5, 9)
      if box.y1 >= r6:
        if lo8((int32(box.x0 <= r7) and (((int32(box.x1 >= r7) and int32(box.z0 <= r8)) and int32(box.z1 >= r8)) and int32(box.y0 <= r6)))) != 0:
          discard self.createChest(region, box, random, 5, 1, 9, 0, "loot_tables/chests/village_two_room_house.json")
          self.unk34 = true
  return true

proc postProcessMobsAt(self: TwoRoomHouse, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "tworoomhouse_postProcessMobsAt".} =
  self.spawnVillagers(region, box, 4, 1, 2, 2)

proc addAdditionalSaveData(self: TwoRoomHouse, tag: CompoundTag) {.impl: "tworoomhouse_addAdditionalSaveData".} =
  tag.putBoolean("Chest", self.unk34)
  VillagePiece_addAdditionalSaveData(self, tag)

proc readAdditionalSaveData(self: TwoRoomHouse, tag: CompoundTag) {.impl: "tworoomhouse_readAdditionalSaveData".} =
  self.unk34 = tag.getBoolean("Chest")
  VillagePiece_readAdditionalSaveData(self, tag)

proc destruct(self: TwoRoomHouse) {.impl: "tworoomhouse_destruct".} =
  discard

proc getType(self: TwoRoomHouse): StructurePieceType {.impl: "tworoomhouse_getType".} =
  sptTwoRoomHouse
