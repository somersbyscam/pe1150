import api, structurestypes
proc findPieceBox(T: typedesc[SHFillerCorridor], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32): BoundingBox {.impl: "shfillercorridor_findPieceBox".} =
  let box = BoundingBox.orientBox(x, y, z, -1, -1, 0, 5, 5, 4, direction)
  let hit = StructurePiece.findCollisionPiece(pieces, box)
  if hit != nil and hit.boundingBox.y0 == box.y0:
    var depth = 3'i32
    while depth >= 1:
      let shorter = BoundingBox.orientBox(x, y, z, -1, -1, 0, 5, 5, depth - 1, direction)
      if not intersects(hit.boundingBox, shorter):
        return BoundingBox.orientBox(x, y, z, -1, -1, 0, 5, 5, depth, direction)
      dec depth
  BoundingBox(x0: high(int32), y0: high(int32), z0: high(int32), x1: -high(int32), y1: -high(int32), z1: -high(int32))

proc construct(self: SHFillerCorridor) {.impl: "shfillercorridor_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 0xff
  self.genDepth = 0
  self.entryDoor = StrongholdPieceSmallDoorType(0)

proc construct(self: SHFillerCorridor, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "shfillercorridor_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.entryDoor = StrongholdPieceSmallDoorType(0)
  self.orientation = direction
  let r1 = random.genrand_int32()
  self.entryDoor = StrongholdPieceSmallDoorType((if (r1 mod 5'u32) > 3'u32: 0'i32 else: [0'i32, 0, 1, 2, 3][int32((r1 mod 5'u32))]))
  self.boundingBox = box
  self.steps = (if (direction or 2) != 2: ((box.x1 + 1) - box.x0) else: ((box.z1 + 1) - box.z0))

proc postProcess(self: SHFillerCorridor, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "shfillercorridor_postProcess".} =
  if self.steps > 0:
    var i = 0'i32
    while true:
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 0, 0, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 1, 0, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 2, 0, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 3, 0, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 4, 0, i, box)
      for j in 1'i32 .. 3'i32:
        self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 0, j, i, box)
        self.placeBlock(region, airBlock, 1, j, i, box)
        self.placeBlock(region, airBlock, 2, j, i, box)
        self.placeBlock(region, airBlock, 3, j, i, box)
        self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 4, j, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 0, 4, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 1, 4, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 2, 4, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 3, 4, i, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 0), 4, 4, i, box)
      if (i + 1) >= self.steps:
        break
      inc i
  return true

proc addAdditionalSaveData(self: SHFillerCorridor, tag: CompoundTag) {.impl: "shfillercorridor_addAdditionalSaveData".} =
  StrongholdPiece_addAdditionalSaveData(self, tag)
  tag.putInt("Steps", self.steps)

proc readAdditionalSaveData(self: SHFillerCorridor, tag: CompoundTag) {.impl: "shfillercorridor_readAdditionalSaveData".} =
  StrongholdPiece_readAdditionalSaveData(self, tag)
  self.steps = tag.getInt("Steps")

proc addChildren(self: SHFillerCorridor, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "shfillercorridor_addChildren".} =
  discard

proc destruct(self: SHFillerCorridor) {.impl: "shfillercorridor_destruct".} =
  discard

proc getType(self: SHFillerCorridor): StructurePieceType {.impl: "shfillercorridor_getType".} =
  sptSHFillerCorridor
