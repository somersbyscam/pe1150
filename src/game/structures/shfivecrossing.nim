import api, structurestypes
proc createPiece(T: typedesc[SHFiveCrossing], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shfivecrossing_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -4, -3, 0, 10, 9, 11, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHFiveCrossing()
      construct(r2, genDepth, random, r1, direction)
      return r2
  return nil

proc construct(self: SHFiveCrossing) {.impl: "shfivecrossing_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHFiveCrossing, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shfivecrossing_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box
  self.leftLow = (int32(lo8((random.genrand_int32() shr 27))) and 1) != 0
  self.leftHigh = (int32(lo8((random.genrand_int32() shr 27))) and 1) != 0
  self.rightLow = (int32(lo8((random.genrand_int32() shr 27))) and 1) != 0
  self.rightHigh = (random.genrand_int32() mod 3'u32) != 0

proc postProcess(self: SHFiveCrossing, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shfivecrossing_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 9, 8, 10, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 4, 3, 0)
  if self.leftLow:
    self.generateBox(region, box, 0, 3, 1, 0, 5, 3, airBlock, airBlock, false)
  if self.rightLow:
    self.generateBox(region, box, 9, 3, 1, 9, 5, 3, airBlock, airBlock, false)
  let c1 = not self.leftHigh
  if not c1:
    self.generateBox(region, box, 0, 5, 7, 0, 7, 9, airBlock, airBlock, false)
  if (if c1: self.rightHigh else: self.rightHigh):
    self.generateBox(region, box, 9, 5, 7, 9, 7, 9, airBlock, airBlock, false)
  self.generateBox(region, box, 5, 1, 10, 7, 3, 10, airBlock, airBlock, false)
  self.generateBox(region, box, 1, 2, 1, 8, 2, 6, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 4, 1, 5, 4, 4, 9, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 8, 1, 5, 8, 4, 9, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 1, 4, 7, 3, 4, 9, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 1, 3, 5, 3, 3, 6, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 1, 3, 4, 3, 3, 4, bid(mStoneSlab), 5, BlockID.AIR, 0, false)
  self.generateBox(region, box, 1, 4, 6, 3, 4, 6, bid(mStoneSlab), 5, BlockID.AIR, 0, false)
  self.generateBox(region, box, 5, 1, 7, 7, 1, 8, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateBox(region, box, 5, 1, 9, 7, 1, 9, bid(mStoneSlab), 5, BlockID.AIR, 0, false)
  self.generateBox(region, box, 5, 2, 7, 7, 2, 7, bid(mStoneSlab), 5, BlockID.AIR, 0, false)
  self.generateBox(region, box, 4, 5, 7, 4, 5, 9, bid(mStoneSlab), 5, BlockID.AIR, 0, false)
  self.generateBox(region, box, 8, 5, 7, 8, 5, 9, bid(mStoneSlab), 5, BlockID.AIR, 0, false)
  self.generateBox(region, box, 5, 5, 7, 7, 5, 9, bid(mDoubleStoneSlab), 0, BlockID.AIR, 0, false)
  self.placeBlock(region, makeFullBlock(bid(mTorch), lo8(self.getTorchData(2))), 6, 5, 6, box)
  return true

proc addAdditionalSaveData(self: SHFiveCrossing, tag: CompoundTag) {.impl: "shfivecrossing_addAdditionalSaveData".} =
  StrongholdPiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("leftLow", self.leftLow)
  tag.putBoolean("leftHigh", self.leftHigh)
  tag.putBoolean("rightLow", self.rightLow)
  tag.putBoolean("rightHigh", self.rightHigh)

proc readAdditionalSaveData(self: SHFiveCrossing, tag: CompoundTag) {.impl: "shfivecrossing_readAdditionalSaveData".} =
  StrongholdPiece_readAdditionalSaveData(self, tag)
  self.leftLow = tag.getBoolean("leftLow")
  self.leftHigh = tag.getBoolean("leftHigh")
  self.rightLow = tag.getBoolean("rightLow")
  self.rightHigh = tag.getBoolean("rightHigh")

proc addChildren(self: SHFiveCrossing, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shfivecrossing_addChildren".} =
  discard self.generateSmallDoorChildForward(SHStartPiece(start), pieces, random, 5, 1)
  if self.leftLow:
    discard self.generateSmallDoorChildLeft(SHStartPiece(start), pieces, random, ((-int32(cast[uint32]((self.orientation - 1)) < 2'u32) and 2) + 3), 1)
  if self.leftHigh:
    discard self.generateSmallDoorChildLeft(SHStartPiece(start), pieces, random, ((int32(cast[uint32]((self.orientation - 1)) > 1'u32) + 3) + int32(cast[uint32]((self.orientation - 1)) > 1'u32)), 7)
  if (if not self.leftHigh: self.rightLow else: self.rightLow):
    discard self.generateSmallDoorChildRight(SHStartPiece(start), pieces, random, ((-int32(cast[uint32]((self.orientation - 1)) < 2'u32) and 2) + 3), 1)
  if self.rightHigh:
    discard self.generateSmallDoorChildRight(SHStartPiece(start), pieces, random, ((int32(cast[uint32]((self.orientation - 1)) > 1'u32) + 3) + int32(cast[uint32]((self.orientation - 1)) > 1'u32)), 7)

proc destruct(self: SHFiveCrossing) {.impl: "shfivecrossing_destruct".} =
  discard

proc getType(self: SHFiveCrossing): StructurePieceType {.impl: "shfivecrossing_getType".} =
  sptSHFiveCrossing
