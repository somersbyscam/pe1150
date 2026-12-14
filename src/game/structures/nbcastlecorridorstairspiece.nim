import api, structurestypes
proc createPiece(T: typedesc[NBCastleCorridorStairsPiece], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbcastlecorridorstairspiece_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -7, 0, 5, 14, 10, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBCastleCorridorStairsPiece()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBCastleCorridorStairsPiece) {.impl: "nbcastlecorridorstairspiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBCastleCorridorStairsPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbcastlecorridorstairspiece_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBCastleCorridorStairsPiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbcastlecorridorstairspiece_addChildren".} =
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 1, 0, true)

proc postProcess(self: NBCastleCorridorStairsPiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbcastlecorridorstairspiece_postProcess".} =
  let r1 = self.getOrientationData(Block.mNetherBrickStairs, 2)
  var i = 0'i32
  var j = 7'i32
  while true:
    self.generateBox(region, box, 0, 0, i, 4, (if j > 0: j else: 1), i, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
    self.generateBox(region, box, 1, ((if j > 0: j else: 1) + 1), i, 3, ((if (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5)) > 13: 13'i32 else: (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5))) - 1), i, airBlock, airBlock, false)
    if i <= 6:
      self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 1, ((if j > 0: j else: 1) + 1), i, box)
      self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 2, ((if j > 0: j else: 1) + 1), i, box)
      self.placeBlock(region, makeFullBlock(bid(mNetherBrickStairs), lo8(r1)), 3, ((if j > 0: j else: 1) + 1), i, box)
    self.generateBox(region, box, 0, (if (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5)) > 13: 13'i32 else: (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5))), i, 4, (if (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5)) > 13: 13'i32 else: (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5))), i, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
    self.generateBox(region, box, 0, ((if j > 0: j else: 1) + 1), i, 0, ((if (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5)) > 13: 13'i32 else: (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5))) - 1), i, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
    self.generateBox(region, box, 4, ((if j > 0: j else: 1) + 1), i, 4, ((if (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5)) > 13: 13'i32 else: (if ((if j > 0: j else: 1) + 5) < (j + 7): (j + 7) else: ((if j > 0: j else: 1) + 5))) - 1), i, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
    if lo8((int32(lo8(i)) and 1)) == 0:
      self.generateBox(region, box, 0, ((if j > 0: j else: 1) + 2), i, 0, ((if j > 0: j else: 1) + 3), i, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
      self.generateBox(region, box, 4, ((if j > 0: j else: 1) + 2), i, 4, ((if j > 0: j else: 1) + 3), i, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 0, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 1, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 2, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 3, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 4, -1, i, box)
    if (j - 1) == -3:
      break
    inc i
    dec j
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBCastleCorridorStairsPiece) {.impl: "nbcastlecorridorstairspiece_destruct".} =
  discard

proc getType(self: NBCastleCorridorStairsPiece): StructurePieceType {.impl: "nbcastlecorridorstairspiece_getType".} =
  sptNBCastleCorridorStairsPiece
