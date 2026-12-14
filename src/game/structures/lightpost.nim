import api, structurestypes

proc findPieceBox(T: typedesc[LightPost], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32): BoundingBox {.impl: "lightpost_findPieceBox".} =
  let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 3, 4, 2, direction)
  if StructurePiece.findCollisionPiece(pieces, box) == nil:
    return box

  BoundingBox(x0: 0x7fffffff, y0: 0x7fffffff, z0: 0x7fffffff, x1: -0x7fffffff, y1: -0x7fffffff, z1: -0x7fffffff)

proc construct(self: LightPost) {.impl: "lightpost_construct".} =
  construct(VillagePiece(self))

proc construct(self: LightPost, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "lightpost_constructV2".} =
  construct(VillagePiece(self), start, genDepth)
  self.orientation = direction
  self.boundingBox = box

proc postProcess(self: LightPost, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "lightpost_postProcess".} =
  if not self.villageGround(region, box, 3):
    return true
  self.generateBox(region, box, 0, 0, 0, 2, 3, 1, airBlock, airBlock, false)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 0, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 1, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 2, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mWool), 15), 1, 3, 0, box)
  if not self.isAbandoned:
    self.placeBlock(region, makeFullBlock(bid(mTorch), uint8(self.getTorchData(3))), 0, 3, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), uint8(self.getTorchData(0))), 1, 3, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), uint8(self.getTorchData(1))), 2, 3, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mTorch), uint8(self.getTorchData(2))), 1, 3, -1, box)
  true

proc destruct(self: LightPost) {.impl: "lightpost_destruct".} =
  discard

proc getType(self: LightPost): StructurePieceType {.impl: "lightpost_getType".} =
  sptLightPost
