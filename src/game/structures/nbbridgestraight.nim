import api, structurestypes
proc createPiece(T: typedesc[NBBridgeStraight], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbbridgestraight_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -1, -3, 0, 5, 10, 19, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBBridgeStraight()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBBridgeStraight) {.impl: "nbbridgestraight_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBBridgeStraight, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbbridgestraight_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBBridgeStraight, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbbridgestraight_addChildren".} =
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 1, 3, false)

proc postProcess(self: NBBridgeStraight, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbbridgestraight_postProcess".} =
  self.generateBox(region, box, 0, 3, 0, 4, 4, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 5, 0, 3, 7, 18, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 5, 0, 0, 5, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 4, 5, 0, 4, 5, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 4, 2, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 13, 4, 2, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 0, 0, 4, 1, 3, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 0, 15, 4, 1, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for i in 0'i32 .. 4'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 18, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 17, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 16, box)
  self.generateBox(region, box, 0, 1, 1, 0, 4, 1, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 3, 4, 0, 4, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 3, 14, 0, 4, 14, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 1, 17, 0, 4, 17, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 4, 1, 1, 4, 4, 1, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 4, 3, 4, 4, 4, 4, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 4, 3, 14, 4, 4, 14, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 4, 1, 17, 4, 4, 17, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBBridgeStraight) {.impl: "nbbridgestraight_destruct".} =
  discard

proc getType(self: NBBridgeStraight): StructurePieceType {.impl: "nbbridgestraight_getType".} =
  sptNBBridgeStraight
