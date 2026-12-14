import api, structurestypes
proc createPiece(T: typedesc[SHLibrary], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shlibrary_createPiece".} =
  var box = BoundingBox.orientBox(x, y, z, -4, -1, 0, 14, 11, 15, direction)
  if box.y0 < 11 or StructurePiece.findCollisionPiece(pieces, box) != nil:
    box = BoundingBox.orientBox(x, y, z, -4, -1, 0, 14, 6, 15, direction)
    if box.y0 < 11 or StructurePiece.findCollisionPiece(pieces, box) != nil:
      return nil
  newSHLibrary(genDepth, random, box, direction)

proc construct(self: SHLibrary) {.impl: "shlibrary_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHLibrary, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shlibrary_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box
  self.isTall = ((box.y1 + 1) - box.y0) > 6

proc postProcess(self: SHLibrary, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shlibrary_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 13, (if self.isTall: 10'i32 else: 5), 14, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 4, 1, 0)
  self.generateMaybeBox(region, box, random, 0.07'f32, 2, 1, 1, 11, 4, 13, bid(mWeb), bid(mWeb), false, false)
  for i in 4'i32 .. 16'i32:
    if lo8((int32(lo8(i)) and 3)) == 0:
      self.generateBox(region, box, 1, 1, (i - 3), 1, 4, (i - 3), makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
      self.generateBox(region, box, 12, 1, (i - 3), 12, 4, (i - 3), makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
      self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(1))), 2, 3, (i - 3), box)
      self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(3))), 11, 3, (i - 3), box)
      if self.isTall:
        self.generateBox(region, box, 1, 6, (i - 3), 1, 9, (i - 3), makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
        self.generateBox(region, box, 12, 6, (i - 3), 12, 9, (i - 3), makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
    else:
      self.generateBox(region, box, 1, 1, (i - 3), 1, 4, (i - 3), makeFullBlock(bid(mBookshelf), 0), makeFullBlock(bid(mBookshelf), 0), false)
      self.generateBox(region, box, 12, 1, (i - 3), 12, 4, (i - 3), makeFullBlock(bid(mBookshelf), 0), makeFullBlock(bid(mBookshelf), 0), false)
      if self.isTall:
        self.generateBox(region, box, 1, 6, (i - 3), 1, 9, (i - 3), makeFullBlock(bid(mBookshelf), 0), makeFullBlock(bid(mBookshelf), 0), false)
        self.generateBox(region, box, 12, 6, (i - 3), 12, 9, (i - 3), makeFullBlock(bid(mBookshelf), 0), makeFullBlock(bid(mBookshelf), 0), false)
  var j = 3'i32
  while true:
    self.generateBox(region, box, 3, 1, j, 4, 3, j, makeFullBlock(bid(mBookshelf), 0), makeFullBlock(bid(mBookshelf), 0), false)
    self.generateBox(region, box, 6, 1, j, 7, 3, j, makeFullBlock(bid(mBookshelf), 0), makeFullBlock(bid(mBookshelf), 0), false)
    self.generateBox(region, box, 9, 1, j, 10, 3, j, makeFullBlock(bid(mBookshelf), 0), makeFullBlock(bid(mBookshelf), 0), false)
    if (j + 2) >= 12:
      break
    j = (j + 2)
  if self.isTall:
    self.generateBox(region, box, 1, 5, 1, 3, 5, 13, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
    self.generateBox(region, box, 10, 5, 1, 12, 5, 13, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
    self.generateBox(region, box, 4, 5, 1, 9, 5, 2, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
    self.generateBox(region, box, 4, 5, 12, 9, 5, 13, makeFullBlock(bid(mWoodPlanks), 0), makeFullBlock(bid(mWoodPlanks), 0), false)
    self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 9, 5, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 8, 5, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mWoodPlanks), 0), 9, 5, 10, box)
    self.generateBox(region, box, 3, 6, 2, 3, 6, 12, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
    self.generateBox(region, box, 10, 6, 2, 10, 6, 10, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
    self.generateBox(region, box, 4, 6, 2, 9, 6, 2, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
    self.generateBox(region, box, 4, 6, 12, 8, 6, 12, makeFullBlock(bid(mFence), 0), makeFullBlock(bid(mFence), 0), false)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 9, 6, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 8, 6, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 9, 6, 10, box)
    let r1 = self.getOrientationData(Block.mLadder, 3)
    self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 10, 1, 13, box)
    self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 10, 2, 13, box)
    self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 10, 3, 13, box)
    self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 10, 4, 13, box)
    self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 10, 5, 13, box)
    self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 10, 6, 13, box)
    self.placeBlock(region, makeFullBlock(bid(mLadder), lo8(r1)), 10, 7, 13, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 6, 9, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 7, 9, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 6, 8, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 7, 8, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 6, 7, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 7, 7, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 5, 7, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 8, 7, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 6, 7, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 6, 7, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 7, 7, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mFence), 0), 7, 7, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(255))), 5, 8, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(255))), 8, 8, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(255))), 6, 8, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(255))), 6, 8, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(255))), 7, 8, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(255))), 7, 8, 8, box)
  let r2 = self.getWorldX(3, 5)
  let r3 = self.getWorldY(3)
  let r4 = self.getWorldZ(3, 5)
  if box.x0 <= r2:
    if box.x1 >= r2:
      if box.z0 <= r4:
        if box.z1 >= r4:
          if box.y0 <= r3:
            if box.y1 >= r3:
              discard self.createChest(region, box, random, 3, 3, 5, 1, "loot_tables/chests/stronghold_library.json")
  if self.isTall:
    let r5 = self.getWorldX(12, 1)
    let r6 = self.getWorldY(8)
    let r7 = self.getWorldZ(12, 1)
    if box.x0 <= r5:
      if box.x1 >= r5:
        if box.z0 <= r7:
          if box.z1 >= r7:
            if box.y0 <= r6:
              if box.y1 >= r6:
                discard self.createChest(region, box, random, 12, 8, 1, 2, "loot_tables/chests/stronghold_library.json")
  return true

proc addAdditionalSaveData(self: SHLibrary, tag: CompoundTag) {.impl: "shlibrary_addAdditionalSaveData".} =
  StrongholdPiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("Tall", self.isTall)

proc readAdditionalSaveData(self: SHLibrary, tag: CompoundTag) {.impl: "shlibrary_readAdditionalSaveData".} =
  StrongholdPiece_readAdditionalSaveData(self, tag)
  self.isTall = tag.getBoolean("Tall")

proc addChildren(self: SHLibrary, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shlibrary_addChildren".} =
  discard

proc destruct(self: SHLibrary) {.impl: "shlibrary_destruct".} =
  discard

proc getType(self: SHLibrary): StructurePieceType {.impl: "shlibrary_getType".} =
  sptSHLibrary
