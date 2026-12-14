import api, structurestypes
proc createPiece(T: typedesc[NBCastleSmallCorridorPiece], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbcastlesmallcorridorpiece_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, 0, 0, 5, 7, 5, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBCastleSmallCorridorPiece()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBCastleSmallCorridorPiece) {.impl: "nbcastlesmallcorridorpiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBCastleSmallCorridorPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbcastlesmallcorridorpiece_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBCastleSmallCorridorPiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbcastlesmallcorridorpiece_addChildren".} =
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 1, 0, true)

proc postProcess(self: NBCastleSmallCorridorPiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbcastlesmallcorridorpiece_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 4, 1, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 4, 5, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 2, 0, 0, 5, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 2, 0, 4, 5, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 3, 1, 0, 4, 1, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 3, 3, 0, 4, 3, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 4, 3, 1, 4, 4, 1, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 4, 3, 3, 4, 4, 3, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 6, 0, 4, 6, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for i in 0'i32 .. 4'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 4, box)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBCastleSmallCorridorPiece) {.impl: "nbcastlesmallcorridorpiece_destruct".} =
  discard

proc getType(self: NBCastleSmallCorridorPiece): StructurePieceType {.impl: "nbcastlesmallcorridorpiece_getType".} =
  sptNBCastleSmallCorridorPiece
