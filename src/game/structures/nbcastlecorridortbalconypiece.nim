import api, structurestypes
proc createPiece(T: typedesc[NBCastleCorridorTBalconyPiece], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "nbcastlecorridortbalconypiece_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, -3, 0, 0, 9, 7, 9, direction)
  if r1.y0 >= 11:
    if StructurePiece.findCollisionPiece(pieces, r1) == nil:
      let r2 = NBCastleCorridorTBalconyPiece()
      r2.genDepth = genDepth
      r2.orientation = direction
      r2.boundingBox = r1
      return r2
  return nil

proc construct(self: NBCastleCorridorTBalconyPiece) {.impl: "nbcastlecorridortbalconypiece_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0

proc construct(self: NBCastleCorridorTBalconyPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "nbcastlecorridortbalconypiece_constructV2".} =
  self.genDepth = genDepth
  self.orientation = direction
  self.boundingBox = box

proc addChildren(self: NBCastleCorridorTBalconyPiece, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "nbcastlecorridortbalconypiece_addChildren".} =
  let r1 = random.genrand_int32()
  discard self.generateChildLeft(NBStartPiece(start), pieces, random, 0, ((-int32(cast[uint32]((self.orientation - 1)) < 2'u32) and 4) or 1), lo8((int32(lo8(r1)) and 7)) != 0)
  let r2 = random.genrand_int32()
  discard self.generateChildRight(NBStartPiece(start), pieces, random, 0, ((-int32(cast[uint32]((self.orientation - 1)) < 2'u32) and 4) or 1), lo8((int32(lo8(r2)) and 7)) != 0)

proc postProcess(self: NBCastleCorridorTBalconyPiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "nbcastlecorridortbalconypiece_postProcess".} =
  self.generateBox(region, box, 0, 0, 0, 8, 1, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 8, 5, 8, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 6, 0, 8, 6, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 0, 2, 0, 2, 5, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 2, 0, 8, 5, 0, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 3, 0, 1, 4, 0, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 7, 3, 0, 7, 4, 0, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 2, 4, 8, 2, 8, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 1, 4, 2, 2, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 6, 1, 4, 7, 2, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 3, 8, 8, 3, 8, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 3, 6, 0, 3, 7, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 8, 3, 6, 8, 3, 7, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 0, 3, 4, 0, 5, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 8, 3, 4, 8, 5, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 3, 5, 2, 5, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 6, 3, 5, 7, 5, 5, makeFullBlock(bid(mNetherBrick), 0), makeFullBlock(bid(mNetherBrick), 0), false)
  self.generateBox(region, box, 1, 4, 5, 1, 5, 5, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  self.generateBox(region, box, 7, 4, 5, 7, 5, 5, makeFullBlock(bid(mNetherFence), 0), makeFullBlock(bid(mNetherFence), 0), false)
  for i in 0'i32 .. 5'i32:
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 0, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 1, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 2, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 3, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 4, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 5, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 6, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 7, -1, i, box)
    self.fillColumnDown(region, makeFullBlock(bid(mNetherBrick), 0), 8, -1, i, box)
  return NetherBridgePiece_postProcess(self, region, random, box)

proc destruct(self: NBCastleCorridorTBalconyPiece) {.impl: "nbcastlecorridortbalconypiece_destruct".} =
  discard

proc getType(self: NBCastleCorridorTBalconyPiece): StructurePieceType {.impl: "nbcastlecorridortbalconypiece_getType".} =
  sptNBCastleCorridorTBalconyPiece
