import api, structurestypes

proc findPieceBox(T: typedesc[StraightRoad], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32): BoundingBox {.impl: "straightroad_findPieceBox".} =
  var n = Math.nextInt(random, 3, 5) * 7
  while true:
    if n < 7:

      return BoundingBox(x0: 0x7fffffff, y0: 0x7fffffff, z0: 0x7fffffff, x1: -0x7fffffff, y1: -0x7fffffff, z1: -0x7fffffff)
    let box = BoundingBox.orientBox(x, y, z, 0, 0, 0, 3, 3, n, direction)
    if StructurePiece.findCollisionPiece(pieces, box) == nil:
      return box
    n -= 7

proc construct(self: StraightRoad) {.impl: "straightroad_construct".} =
  construct(VillagePiece(self))
  self.length = 0

proc construct(self: StraightRoad, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "straightroad_constructV2".} =
  construct(VillagePiece(self), start, genDepth)
  self.orientation = direction
  self.boundingBox = box
  self.length = max((box.z1 + 1) - box.z0, (box.x1 + 1) - box.x0)

proc addAdditionalSaveData(self: StraightRoad, tag: CompoundTag) {.impl: "straightroad_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)
  tag.putInt("Length", self.length)

proc readAdditionalSaveData(self: StraightRoad, tag: CompoundTag) {.impl: "straightroad_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)
  self.length = tag.getInt("Length")

proc addChildren(self: StraightRoad, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "straightroad_addChildren".} =
  let st = StartPiece(start)
  var placed = false
  var i = int32(random.genrand_int32() mod 5'u32)
  while i < self.length - 8:
    let c = self.generateHouseNorthernLeft(st, pieces, random, 0, i)
    if c != nil:
      i += max((c.boundingBox.x1 + 1) - c.boundingBox.x0, (c.boundingBox.z1 + 1) - c.boundingBox.z0)
      placed = true
    i = i + 2 + int32(random.genrand_int32() mod 5'u32)
  var j = int32(random.genrand_int32() mod 5'u32)
  while j < self.length - 8:
    let c = self.generateHouseNorthernRight(st, pieces, random, 0, j)
    if c != nil:
      j += max((c.boundingBox.x1 + 1) - c.boundingBox.x0, (c.boundingBox.z1 + 1) - c.boundingBox.z0)
      placed = true
    j = j + 2 + int32(random.genrand_int32() mod 5'u32)
  if not placed:
    return
  let b = self.boundingBox
  if random.genrand_int32() mod 3'u32 != 0:
    case self.orientation
    of 0:
      discard self.generateAndAddRoadPiece(st, pieces, random, b.x0 - 1, b.y0, b.z1 - 2, 1, self.genDepth)
    of 1:
      discard self.generateAndAddRoadPiece(st, pieces, random, b.x0, b.y0, b.z0 - 1, 2, self.genDepth)
    of 2:
      discard self.generateAndAddRoadPiece(st, pieces, random, b.x0 - 1, b.y0, b.z0, 1, self.genDepth)
    of 3:
      discard self.generateAndAddRoadPiece(st, pieces, random, b.x1 - 2, b.y0, b.z0 - 1, 2, self.genDepth)
    else: discard
  if random.genrand_int32() mod 3'u32 != 0:
    case self.orientation
    of 0:
      discard self.generateAndAddRoadPiece(st, pieces, random, b.x1 + 1, b.y0, b.z1 - 2, 3, self.genDepth)
    of 1:
      discard self.generateAndAddRoadPiece(st, pieces, random, b.x0, b.y0, b.z1 + 1, 0, self.genDepth)
    of 2:
      discard self.generateAndAddRoadPiece(st, pieces, random, b.x1 + 1, b.y0, b.z0, 3, self.genDepth)
    of 3:
      discard self.generateAndAddRoadPiece(st, pieces, random, b.x1 - 2, b.y0, b.z1 + 1, 0, self.genDepth)
    else: discard

proc postProcess(self: StraightRoad, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "straightroad_postProcess".} =
  let path = self.biomeBlock(makeFullBlock(bid(mGrassPathBlock), 0))
  let planks = self.biomeBlock(makeFullBlock(bid(mWoodPlanks), 0))
  var x = self.boundingBox.x0
  while x <= self.boundingBox.x1:
    var z = self.boundingBox.z0
    while z <= self.boundingBox.z1:
      if box.y1 > 0x3f and box.x0 <= x and x <= box.x1 and box.z0 <= z and z <= box.z1 and box.y0 < 0x41:
        let y = int32(int16(region.getAboveTopSolidBlock(x, z, true, false))) - 1
        let blk = if not region.getMaterial(x, y, z).isLiquid: path else: planks
        discard region.setBlockAndData(x, y, z, blk, 4)
      inc z
    inc x
  true

proc destruct(self: StraightRoad) {.impl: "straightroad_destruct".} =
  discard

proc getType(self: StraightRoad): StructurePieceType {.impl: "straightroad_getType".} =
  sptStraightRoad
