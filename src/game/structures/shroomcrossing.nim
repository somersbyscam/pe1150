import api, structurestypes
proc createPiece(T: typedesc[SHRoomCrossing], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shroomcrossing_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -4, -1, 0, 11, 7, 11, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHRoomCrossing()
      r2.boundingBox = BoundingBox()
      r2.genDepth = genDepth
      r2.entryDoor = StrongholdPieceSmallDoorType(0)
      r2.orientation = direction
      let r3 = random.genrand_int32()
      r2.entryDoor = StrongholdPieceSmallDoorType((if (r3 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r3 mod 5'u32))]))
      r2.boundingBox = r1
      r2.roomType = int32((random.genrand_int32() mod 5'u32))
      return r2
  return nil

proc construct(self: SHRoomCrossing) {.impl: "shroomcrossing_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHRoomCrossing, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shroomcrossing_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box
  self.roomType = int32((random.genrand_int32() mod 5'u32))

proc postProcess(self: SHRoomCrossing, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shroomcrossing_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 10, 6, 10, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 4, 1, 0)
  self.generateBox(region, box, 4, 1, 10, 6, 3, 10, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 1, 4, 0, 3, 6, airBlock, airBlock, false)
  self.generateBox(region, box, 10, 1, 4, 10, 3, 6, airBlock, airBlock, false)
  if self.roomType == 0:
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 5, 1, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 5, 2, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 5, 3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(3))), 4, 3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(1))), 6, 3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(2))), 5, 3, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(0))), 5, 3, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 0), 4, 1, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 0), 4, 1, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 0), 4, 1, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 0), 6, 1, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 0), 6, 1, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 0), 6, 1, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 0), 5, 1, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 0), 5, 1, 6, box)
  else:
    if self.roomType != 1:
      if self.roomType == 2:
        for i in 1'i32 .. 9'i32:
          self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 1, 3, i, box)
          self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 9, 3, i, box)
        for j in 1'i32 .. 9'i32:
          self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), j, 3, 1, box)
          self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), j, 3, 9, box)
        self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 5, 1, 4, box)
        self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 5, 1, 6, box)
        self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 5, 3, 4, box)
        self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 5, 3, 6, box)
        self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 4, 1, 5, box)
        self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 6, 1, 5, box)
        self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 4, 3, 5, box)
        self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 6, 3, 5, box)
        for k in 1'i32 .. 3'i32:
          self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 4, k, 4, box)
          self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 6, k, 4, box)
          self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 4, k, 6, box)
          self.placeBlock(region, makeFullBlock(bid(mCobblestone), 0), 6, k, 6, box)
        self.placeBlock(region, makeFullBlock(bid(mTorch), 0), 5, 3, 5, box)
        for m in -2'i32 .. 4'i32:
          self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 2, 3, (m + 4), box)
          self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 3, 3, (m + 4), box)
          if cast[uint32](m) >= 3'u32:
            self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 4, 3, (m + 4), box)
            self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 5, 3, (m + 4), box)
            self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 6, 3, (m + 4), box)
          self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 7, 3, (m + 4), box)
          self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 8, 3, (m + 4), box)
        self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(self.getOrientationData(Block.mLadder, 4))), 9, 1, 3, box)
        self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(self.getOrientationData(Block.mLadder, 4))), 9, 2, 3, box)
        self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(self.getOrientationData(Block.mLadder, 4))), 9, 3, 3, box)
        discard self.createChest(region, box, random, 3, 4, 8, 1, "loot_tables/chests/stronghold_crossing.json")
      return true
    for n in 3'i32 .. 7'i32:
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 3, 1, n, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 7, 1, n, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), n, 1, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), n, 1, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 5, 1, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 5, 2, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 5, 3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mFlowingWater), 0), 5, 4, 5, box)
  return true

proc addAdditionalSaveData(self: SHRoomCrossing, tag: CompoundTag) {.impl: "shroomcrossing_addAdditionalSaveData".} =
  StrongholdPiece_addAdditionalSaveData(self, tag)
  tag.putInt("Type", self.roomType)

proc readAdditionalSaveData(self: SHRoomCrossing, tag: CompoundTag) {.impl: "shroomcrossing_readAdditionalSaveData".} =
  StrongholdPiece_readAdditionalSaveData(self, tag)
  self.roomType = tag.getInt("Type")

proc addChildren(self: SHRoomCrossing, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shroomcrossing_addChildren".} =
  discard self.generateSmallDoorChildForward(SHStartPiece(start), pieces, random, 4, 1)
  discard self.generateSmallDoorChildLeft(SHStartPiece(start), pieces, random, 1, 4)
  discard self.generateSmallDoorChildRight(SHStartPiece(start), pieces, random, 1, 4)

proc destruct(self: SHRoomCrossing) {.impl: "shroomcrossing_destruct".} =
  discard

proc getType(self: SHRoomCrossing): StructurePieceType {.impl: "shroomcrossing_getType".} =
  sptSHRoomCrossing
