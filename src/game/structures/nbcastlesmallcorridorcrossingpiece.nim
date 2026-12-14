import api, structurestypes
proc createPiece(T: typedesc[NBCastleSmallCorridorCrossingPiece], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbcastlesmallcorridorcrossingpiece_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, 0, 0, 5, 7, 5, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBCastleSmallCorridorCrossingPiece()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBCastleSmallCorridorCrossingPiece) {.impl: "nbcastlesmallcorridorcrossingpiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBCastleSmallCorridorCrossingPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbcastlesmallcorridorcrossingpiece_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBCastleSmallCorridorCrossingPiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbcastlesmallcorridorcrossingpiece_addChildren".} =
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 1, 0, true)
  discard self.generateChildLeft(NBStartPiece(start), pieces, random, 0, 1, true)
  discard self.generateChildRight(NBStartPiece(start), pieces, random, 0, 1, true)

proc postProcess(self: NBCastleSmallCorridorCrossingPiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbcastlesmallcorridorcrossingpiece_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 1, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 4, 5, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 2, 0, 0, 5, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 2, 0, 4, 5, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 4, 0, 5, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 2, 4, 4, 5, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 6, 0, 4, 6, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for i in 0'i32 .. 4'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 4, box)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBCastleSmallCorridorCrossingPiece) {.impl: "nbcastlesmallcorridorcrossingpiece_destruct".} =
  discard

proc getType(self: NBCastleSmallCorridorCrossingPiece): StructurePieceType {.impl: "nbcastlesmallcorridorcrossingpiece_getType".} =
  sptNBCastleSmallCorridorCrossingPiece
