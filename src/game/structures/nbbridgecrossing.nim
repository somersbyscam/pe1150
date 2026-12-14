import api, structurestypes
proc createPiece(T: typedesc[NBBridgeCrossing], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbbridgecrossing_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -8, -3, 0, 19, 10, 19, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBBridgeCrossing()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBBridgeCrossing) {.impl: "nbbridgecrossing_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBBridgeCrossing, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbbridgecrossing_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc construct(self: NBBridgeCrossing, random: var Random, x: int32, z: int32) {.impl: "nbbridgecrossing_constructV3".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.orientation = int32((random.genrand_int32() and 3'u32))
  self.boundingBox.x0 = x
  self.boundingBox.y0 = 64
  self.boundingBox.z0 = z
  self.boundingBox.x1 = (x + 18)
  self.boundingBox.y1 = 73
  self.boundingBox.z1 = (z + 18)

proc addChildren(self: NBBridgeCrossing, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbbridgecrossing_addChildren".} =
  discard self.generateChildForward(NBStartPiece(start), pieces, random, 8, 3, false)
  discard self.generateChildLeft(NBStartPiece(start), pieces, random, 3, 8, false)
  discard self.generateChildRight(NBStartPiece(start), pieces, random, 3, 8, false)

proc postProcess(self: NBBridgeCrossing, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbbridgecrossing_postProcess".} =
  self.generateBox(region, box, 7, 3, 0, 11, 4, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 3, 7, 18, 4, 11, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 8, 5, 0, 10, 7, 18, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 5, 8, 18, 7, 10, airBlock, airBlock, false)
  self.generateBox(region, box, 7, 5, 0, 7, 5, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 7, 5, 11, 7, 5, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 11, 5, 0, 11, 5, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 11, 5, 11, 11, 5, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 5, 7, 7, 5, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 11, 5, 7, 18, 5, 7, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 5, 11, 7, 5, 11, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 11, 5, 11, 18, 5, 11, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 7, 2, 0, 11, 2, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 7, 2, 13, 11, 2, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 7, 0, 0, 11, 1, 3, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 7, 0, 15, 11, 1, 18, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  for i in 7'i32 .. 11'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 0, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 18, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 1, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 17, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 2, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), i, -1, 16, box)
  self.generateBox(region, box, 0, 2, 7, 5, 2, 11, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 13, 2, 7, 18, 2, 11, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 0, 7, 3, 1, 11, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 15, 0, 7, 18, 1, 11, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  var k = 18'i32
  for j in 0'i32 .. 2'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), j, -1, 7, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 7, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), j, -1, 8, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 8, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), j, -1, 9, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 9, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), j, -1, 10, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 10, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), j, -1, 11, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), k, -1, 11, box)
    dec k
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBBridgeCrossing) {.impl: "nbbridgecrossing_destruct".} =
  discard

proc getType(self: NBBridgeCrossing): StructurePieceType {.impl: "nbbridgecrossing_getType".} =
  sptNBBridgeCrossing
