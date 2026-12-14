import api, structurestypes

proc findCrossing(T: typedesc[MineshaftCrossing], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32): BoundingBox {.impl: "mineshaftcrossing_findCrossing".} =
  var box = BoundingBox(x0: x, y0: y, z0: z, x1: x, y1: y + 2, z1: z)
  if (random.genrand_int32() and 3'u32) == 0:
    box.y1 = y + 6
  case direction
  of 0:
    box.x0 = x - 1
    box.x1 = x + 3
    box.z1 = z + 4
  of 1:
    box.x0 = x - 4
    box.z0 = z - 1
    box.z1 = z + 3
  of 2:
    box.x0 = x - 1
    box.x1 = x + 3
    box.z0 = z - 4
  of 3:
    box.x1 = x + 4
    box.z0 = z - 1
    box.z1 = z + 3
  else: discard
  if StructurePiece.findCollisionPiece(pieces, box) == nil:
    return box

  BoundingBox(x0: 0x7fffffff, y0: 0x7fffffff, z0: 0x7fffffff, x1: -0x7fffffff, y1: -0x7fffffff, z1: -0x7fffffff)

proc construct(self: MineshaftCrossing, data: var MineshaftData) {.impl: "mineshaftcrossing_construct".} =
  self.orientation = 0xff
  self.genDepth = 0
  self.data = data

proc construct(self: MineshaftCrossing, data: var MineshaftData, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "mineshaftcrossing_constructV2".} =
  self.orientation = 0xff
  self.genDepth = genDepth
  self.data = data
  self.direction = direction
  self.boundingBox = box
  self.isTwoFloored = 3 < (box.y1 + 1) - box.y0

proc addChildren(self: MineshaftCrossing, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "mineshaftcrossing_addChildren".} =
  let depth = self.genDepth
  let b = self.boundingBox
  case self.direction
  of 0:
    discard self.generateAndAddPiece(start, pieces, random, b.x0 + 1, b.y0, b.z1 + 1, 0, depth)
    discard self.generateAndAddPiece(start, pieces, random, b.x0 - 1, b.y0, b.z0 + 1, 1, depth)
    discard self.generateAndAddPiece(start, pieces, random, b.x1 + 1, b.y0, b.z0 + 1, 3, depth)
  of 1:
    discard self.generateAndAddPiece(start, pieces, random, b.x0 + 1, b.y0, b.z0 - 1, 2, depth)
    discard self.generateAndAddPiece(start, pieces, random, b.x0 + 1, b.y0, b.z1 + 1, 0, depth)
    discard self.generateAndAddPiece(start, pieces, random, b.x0 - 1, b.y0, b.z0 + 1, 1, depth)
  of 2:
    discard self.generateAndAddPiece(start, pieces, random, b.x0 + 1, b.y0, b.z0 - 1, 2, depth)
    discard self.generateAndAddPiece(start, pieces, random, b.x0 - 1, b.y0, b.z0 + 1, 1, depth)
    discard self.generateAndAddPiece(start, pieces, random, b.x1 + 1, b.y0, b.z0 + 1, 3, depth)
  of 3:
    discard self.generateAndAddPiece(start, pieces, random, b.x0 + 1, b.y0, b.z0 - 1, 2, depth)
    discard self.generateAndAddPiece(start, pieces, random, b.x0 + 1, b.y0, b.z1 + 1, 0, depth)
    discard self.generateAndAddPiece(start, pieces, random, b.x1 + 1, b.y0, b.z0 + 1, 3, depth)
  else: discard
  if self.isTwoFloored:
    if (random.genrand_int32() and 0x8000000'u32) != 0:
      discard self.generateAndAddPiece(start, pieces, random, b.x0 + 1, b.y0 + 4, b.z0 - 1, 2, depth)
    if (random.genrand_int32() and 0x8000000'u32) != 0:
      discard self.generateAndAddPiece(start, pieces, random, b.x0 - 1, b.y0 + 4, b.z0 + 1, 1, depth)
    if (random.genrand_int32() and 0x8000000'u32) != 0:
      discard self.generateAndAddPiece(start, pieces, random, b.x1 + 1, b.y0 + 4, b.z0 + 1, 3, depth)
    if (random.genrand_int32() and 0x8000000'u32) != 0:
      discard self.generateAndAddPiece(start, pieces, random, b.x0 + 1, b.y0 + 4, b.z1 + 1, 0, depth)

proc placeSupportPillar(self: MineshaftCrossing, region: BlockSource, box: BoundingBox, x: int32, y0: int32, z: int32, y1: int32) {.impl: "mineshaftcrossing_placeSupportPillar".} =
  if self.getBlock(region, x, y1 + 1, z, box).value != 0:
    let plank = FullBlock(id: self.data.plankId, data: self.data.plankData)
    self.generateBox(region, box, x, y0, z, x, y1, z, plank, airBlock, false)

proc postProcess(self: MineshaftCrossing, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "mineshaftcrossing_postProcess".} =
  if self.edgesLiquid(region, box):
    return false
  let b = self.boundingBox
  if not self.isTwoFloored:
    self.generateBox(region, box, b.x0 + 1, b.y0, b.z0, b.x1 - 1, b.y1, b.z1, airBlock, airBlock, false)
    self.generateBox(region, box, b.x0, b.y0, b.z0 + 1, b.x1, b.y1, b.z1 - 1, airBlock, airBlock, false)
  else:
    self.generateBox(region, box, b.x0 + 1, b.y0, b.z0, b.x1 - 1, b.y0 + 2, b.z1, airBlock, airBlock, false)
    self.generateBox(region, box, b.x0, b.y0, b.z0 + 1, b.x1, b.y0 + 2, b.z1 - 1, airBlock, airBlock, false)
    self.generateBox(region, box, b.x0 + 1, b.y1 - 2, b.z0, b.x1 - 1, b.y1, b.z1, airBlock, airBlock, false)
    self.generateBox(region, box, b.x0, b.y1 - 2, b.z0 + 1, b.x1, b.y1, b.z1 - 1, airBlock, airBlock, false)
    self.generateBox(region, box, b.x0 + 1, b.y0 + 3, b.z0 + 1, b.x1 - 1, b.y0 + 3, b.z1 - 1, airBlock, airBlock, false)
  self.placeSupportPillar(region, box, b.x0 + 1, b.y0, b.z0 + 1, b.y1)
  self.placeSupportPillar(region, box, b.x0 + 1, b.y0, b.z1 - 1, b.y1)
  self.placeSupportPillar(region, box, b.x1 - 1, b.y0, b.z0 + 1, b.y1)
  self.placeSupportPillar(region, box, b.x1 - 1, b.y0, b.z1 - 1, b.y1)
  let plank = FullBlock(id: self.data.plankId, data: self.data.plankData)
  var x = b.x0
  while x <= b.x1:
    var z = b.z0
    while z <= b.z1:
      if self.isAir(region, x, b.y0 - 1, z, box):
        if not self.isAboveGround(x, b.y0 - 1, z, region):
          self.placeBlock(region, plank, x, b.y0 - 1, z, box)
      inc z
    inc x
  true

proc addAdditionalSaveData(self: MineshaftCrossing, tag: CompoundTag) {.impl: "mineshaftcrossing_addAdditionalSaveData".} =
  tag.putBoolean("tf", self.isTwoFloored)
  tag.putInt("D", self.direction)

proc readAdditionalSaveData(self: MineshaftCrossing, tag: CompoundTag) {.impl: "mineshaftcrossing_readAdditionalSaveData".} =
  self.isTwoFloored = tag.getBoolean("tf")
  self.direction = tag.getInt("D")

proc destruct(self: MineshaftCrossing) {.impl: "mineshaftcrossing_destruct".} =
  discard

proc getType(self: MineshaftCrossing): StructurePieceType {.impl: "mineshaftcrossing_getType".} =
  sptMineshaftCrossing
