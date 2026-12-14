import api, structurestypes

proc construct(self: Well, start: StartPiece, genDepth: int32, random: var Random, x: int32, z: int32) {.impl: "well_construct".} =
  self.orientation = 0xff
  self.genDepth = 0
  self.horizPos = -1
  self.orientation = int32(random.genrand_int32() and 3'u32)
  self.boundingBox = BoundingBox(x0: x, y0: 0x40, z0: z, x1: x + 5, y1: 0x4e, z1: z + 5)

proc construct(self: Well) {.impl: "well_constructV2".} =
  self.orientation = 0xff
  self.genDepth = 0
  self.horizPos = -1

proc construct(self: Well, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "well_constructV3".} =
  construct(VillagePiece(self), start, genDepth)
  self.orientation = direction
  self.boundingBox = box

proc postProcess(self: Well, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "well_postProcess".} =
  if self.horizPos < 0:
    let h = self.getAverageGroundHeight(region, box)
    self.horizPos = h
    if h < 0:
      return true
    self.boundingBox.y0 = (h - self.boundingBox.y1) + 3 + self.boundingBox.y0
    self.boundingBox.y1 = h + 3
  var stone = bid(mCobblestone)
  if self.isAbandoned and 0.4000000059604645'f32 < random.nextFloat():
    stone = bid(mMossyCobblestone)
  self.generateBox(region, box, 1, 0, 1, 4, 0xc, 4, makeFullBlock(stone, 0), makeFullBlock(bid(mStillWater), 0), false)
  self.placeBlock(region, airBlock, 2, 0xc, 2, box)
  self.placeBlock(region, airBlock, 3, 0xc, 2, box)
  self.placeBlock(region, airBlock, 2, 0xc, 3, box)
  self.placeBlock(region, airBlock, 3, 0xc, 3, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 0xd, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 0xe, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 0xd, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 0xe, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 0xd, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 1, 0xe, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 0xd, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mFence), 0), 4, 0xe, 4, box)
  var local: Random
  local.setSeed(random.seed)
  if self.selector == nil:
    StructurePiece_generateBox(self, region, box, 1, 0xf, 1, 4, 0xf, 4, makeFullBlock(bid(mCobblestone), 0), makeFullBlock(bid(mCobblestone), 0), false)
  else:
    self.generateBox(region, box, 1, 0xf, 1, 4, 0xf, 4, false, local, self.selector)
  let path = makeFullBlock(bid(mGrassPathBlock), 0)
  for z in 0'i32 .. 5'i32:
    if z == 0 or z == 5:
      for x in 0'i32 .. 5'i32:
        self.placeBlock(region, path, x, 0xb, z, box)
        self.generateAirColumnUp(region, x, 0xc, z, box)
    else:
      self.placeBlock(region, path, 0, 0xb, z, box)
      self.generateAirColumnUp(region, 0, 0xc, z, box)
      self.placeBlock(region, path, 5, 0xb, z, box)
      self.generateAirColumnUp(region, 5, 0xc, z, box)
  true

proc destruct(self: Well) {.impl: "well_destruct".} =
  discard

proc getType(self: Well): StructurePieceType {.impl: "well_getType".} =
  sptWell
