import api, structurestypes
proc createPiece(T: typedesc[SHStairsDown], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shstairsdown_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -7, 0, 5, 11, 5, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHStairsDown()
      r2.boundingBox = BoundingBox()
      r2.genDepth = genDepth
      r2.entryDoor = StrongholdPieceSmallDoorType(0)
      r2.isSource = false
      r2.orientation = direction
      let r3 = random.genrand_int32()
      r2.entryDoor = StrongholdPieceSmallDoorType((if (r3 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r3 mod 5'u32))]))
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: SHStairsDown) {.impl: "shstairsdown_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.isSource = false

proc construct(self: SHStairsDown, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shstairsdown_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.isSource = false
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box

proc construct(self: SHStairsDown, genDepth: int32, random: var Random, x: int32, z: int32) {.impl: "shstairsdown_constructV3".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.isSource = true
  self.orientation = int32((random.genrand_int32() and 3'u32))
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.boundingBox.x0 = x
  self.boundingBox.y0 = 64
  self.boundingBox.z0 = z
  self.boundingBox.x1 = (x + 4)
  self.boundingBox.y1 = 74
  self.boundingBox.z1 = (z + 4)

proc postProcess(self: SHStairsDown, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shstairsdown_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 10, 4, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 1, 7, 0)
  let r1 = Block.mWoodenDoor.getBlockState(BlockStateBlockStates(11))
  discard r1.getMask()
  self.generateBox(region, box, 1, 1, 4, 3, 3, 4, airBlock, airBlock, false)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 2, 6, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 1, 5, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 1, 6, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 1, 5, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 1, 4, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 1, 5, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 2, 4, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 3, 3, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 3, 4, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 3, 3, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 3, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 3, 3, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 2, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 1, 1, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 1, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 1, 1, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 5), 1, 1, 3, box)
  return true

proc addAdditionalSaveData(self: SHStairsDown, tag: CompoundTag) {.impl: "shstairsdown_addAdditionalSaveData".} =
  StrongholdPiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("Source", self.isSource)

proc readAdditionalSaveData(self: SHStairsDown, tag: CompoundTag) {.impl: "shstairsdown_readAdditionalSaveData".} =
  StrongholdPiece_readAdditionalSaveData(self, tag)
  self.isSource = tag.getBoolean("Source")

proc addChildren(self: SHStairsDown, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shstairsdown_addChildren".} =
  if self.isSource:
    SHStartPiece(start).imposedPiece = "FiveCrossing"
  discard self.generateSmallDoorChildForward(SHStartPiece(start), pieces, random, 1, 1)

proc destruct(self: SHStairsDown) {.impl: "shstairsdown_destruct".} =
  discard

proc getType(self: SHStairsDown): StructurePieceType {.impl: "shstairsdown_getType".} =
  sptSHStairsDown
