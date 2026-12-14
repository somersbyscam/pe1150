import api, structurestypes
proc createPiece(T: typedesc[NBStairsRoom], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbstairsroom_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -2, 0, 0, 7, 11, 7, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBStairsRoom()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBStairsRoom) {.impl: "nbstairsroom_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBStairsRoom, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbstairsroom_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBStairsRoom, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbstairsroom_addChildren".} =
  discard self.generateChildRight(NBStartPiece(start), pieces, random, 6, 2, false)

proc postProcess(self: NBStairsRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbstairsroom_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 6, 1, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 6, 10, 6, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 2, 0, 1, 8, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 5, 2, 0, 6, 8, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 1, 0, 8, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 2, 1, 6, 8, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 2, 6, 5, 8, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 3, 2, 0, 5, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 6, 3, 2, 6, 5, 2, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 6, 3, 4, 6, 5, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mNetherBrick), 0), 5, 2, 5, box)
  self.generateBox(region, box, 4, 2, 5, 4, 3, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 3, 2, 5, 3, 4, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 2, 5, 2, 5, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 2, 5, 1, 6, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 7, 1, 5, 7, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 8, 2, 6, 8, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 2, 6, 0, 4, 8, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 5, 0, 4, 5, 0, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  for i in 0'i32 .. 6'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 5, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 6, box)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBStairsRoom) {.impl: "nbstairsroom_destruct".} =
  discard

proc getType(self: NBStairsRoom): StructurePieceType {.impl: "nbstairsroom_getType".} =
  sptNBStairsRoom
