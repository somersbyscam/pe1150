import api, structurestypes
proc createPiece(T: typedesc[NBRoomCrossing], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbroomcrossing_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -2, 0, 0, 7, 9, 7, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBRoomCrossing()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBRoomCrossing) {.impl: "nbroomcrossing_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBRoomCrossing, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbroomcrossing_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBRoomCrossing, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbroomcrossing_addChildren".} =
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 2, 0, false)
  discard self.generateChildLeft(NBStartPiece(start), pieces, random, 0, 2, false)
  discard self.generateChildRight(NBStartPiece(start), pieces, random, 0, 2, false)

proc postProcess(self: NBRoomCrossing, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbroomcrossing_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 6, 1, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 6, 7, 6, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 2, 0, 1, 6, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 6, 1, 6, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 5, 2, 0, 6, 6, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 5, 2, 6, 6, 6, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 0, 6, 1, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 5, 0, 6, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 2, 0, 6, 6, 1, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 2, 5, 6, 6, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 6, 0, 4, 6, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 5, 0, 4, 5, 0, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 2, 6, 6, 4, 6, 6, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 2, 5, 6, 4, 5, 6, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 6, 2, 0, 6, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 5, 2, 0, 5, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 6, 6, 2, 6, 6, 4, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 5, 2, 6, 5, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  for i in 0'i32 .. 6'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 3, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 4, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 5, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 6, box)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBRoomCrossing) {.impl: "nbroomcrossing_destruct".} =
  discard

proc getType(self: NBRoomCrossing): StructurePieceType {.impl: "nbroomcrossing_getType".} =
  sptNBRoomCrossing
