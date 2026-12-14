import api, structurestypes

proc findStairs(T: typedesc[MineshaftStairs], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32): BoundingBox {.impl: "mineshaftstairs_findStairs".} =
  var box = BoundingBox(x0: x, y0: y - 5, z0: z, x1: x, y1: y + 2, z1: z)
  case direction
  of 0:
    box.x1 = x + 2
    box.z1 = z + 8
  of 1:
    box.x0 = x - 8
    box.z1 = z + 2
  of 2:
    box.x1 = x + 2
    box.z0 = z - 8
  of 3:
    box.x1 = x + 8
    box.z1 = z + 2
  else: discard
  if StructurePiece.findCollisionPiece(pieces, box) == nil:
    return box

  BoundingBox(x0: 0x7fffffff, y0: 0x7fffffff, z0: 0x7fffffff, x1: -0x7fffffff, y1: -0x7fffffff, z1: -0x7fffffff)

proc construct(self: MineshaftStairs, data: var MineshaftData) {.impl: "mineshaftstairs_construct".} =
  self.orientation = 0xff
  self.genDepth = 0
  self.data = data

proc construct(self: MineshaftStairs, data: var MineshaftData, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "mineshaftstairs_constructV2".} =
  self.orientation = direction
  self.genDepth = genDepth
  self.data = data
  self.boundingBox = box

proc addChildren(self: MineshaftStairs, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "mineshaftstairs_addChildren".} =
  let b = self.boundingBox
  case self.orientation
  of 0:
    discard self.generateAndAddPiece(start, pieces, random, b.x0, b.y0, b.z1 + 1, 0, self.genDepth)
  of 1:
    discard self.generateAndAddPiece(start, pieces, random, b.x0 - 1, b.y0, b.z0, 1, self.genDepth)
  of 2:
    discard self.generateAndAddPiece(start, pieces, random, b.x0, b.y0, b.z0 - 1, 2, self.genDepth)
  of 3:
    discard self.generateAndAddPiece(start, pieces, random, b.x1 + 1, b.y0, b.z0, 3, self.genDepth)
  else: discard

proc postProcess(self: MineshaftStairs, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "mineshaftstairs_postProcess".} =
  if self.edgesLiquid(region, box):
    return false
  self.generateBox(region, box, 0, 5, 0, 2, 7, 1, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 0, 7, 2, 2, 8, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 4, 2, 2, 7, 2, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 3, 3, 2, 6, 3, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 2, 4, 2, 5, 4, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 1, 5, 2, 4, 5, airBlock, airBlock, false)
  self.generateBox(region, box, 0, 1, 6, 2, 3, 6, airBlock, airBlock, false)
  true

proc destruct(self: MineshaftStairs) {.impl: "mineshaftstairs_destruct".} =
  discard

proc getType(self: MineshaftStairs): StructurePieceType {.impl: "mineshaftstairs_getType".} =
  sptMineshaftStairs

proc addAdditionalSaveData(self: MineshaftStairs, tag: CompoundTag) {.impl: "mineshaftstairs_addAdditionalSaveData".} =
  discard

proc readAdditionalSaveData(self: MineshaftStairs, tag: CompoundTag) {.impl: "mineshaftstairs_readAdditionalSaveData".} =
  discard
