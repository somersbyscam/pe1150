import api, structurestypes
proc createPiece(T: typedesc[SHStraightStairsDown], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "shstraightstairsdown_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -7, 0, 5, 11, 8, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = SHStraightStairsDown()
      r2.boundingBox = BoundingBox()
      r2.genDepth = genDepth
      r2.entryDoor = StrongholdPieceSmallDoorType(0)
      r2.orientation = direction
      let r3 = random.genrand_int32()
      r2.entryDoor = StrongholdPieceSmallDoorType((if (r3 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r3 mod 5'u32))]))
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: SHStraightStairsDown) {.impl: "shstraightstairsdown_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHStraightStairsDown, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shstraightstairsdown_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box

proc postProcess(self: SHStraightStairsDown, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shstraightstairsdown_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 10, 7, false, random, StrongholdPiece.smoothStoneSelector)
  self.generateSmallDoor(region, random, box, self.entryDoor, 1, 7, 0)
  let r1 = Block.mWoodenDoor.getBlockState(BlockStateBlockStates(11))
  discard r1.getMask()
  self.generateBox(region, box, 1, 1, 7, 3, 3, 7, airBlock, airBlock, false)
  let r2 = self.getOrientationData(Block.mStoneStairs, 2)
  var i = 0'i32
  var j = 6'i32
  while true:
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(r2)), 1, j, (i + 1), box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(r2)), 2, j, (i + 1), box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), lo8(r2)), 3, j, (i + 1), box)
    if i < 5:
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 1, (j - 1), (i + 1), box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 2, (j - 1), (i + 1), box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 3, (j - 1), (i + 1), box)
    if (j - 1) == 0:
      break
    inc i
    dec j
  return true

proc addChildren(self: SHStraightStairsDown, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shstraightstairsdown_addChildren".} =
  discard self.generateSmallDoorChildForward(SHStartPiece(start), pieces, random, 1, 1)

proc destruct(self: SHStraightStairsDown) {.impl: "shstraightstairsdown_destruct".} =
  discard

proc getType(self: SHStraightStairsDown): StructurePieceType {.impl: "shstraightstairsdown_getType".} =
  sptSHStairsDown
