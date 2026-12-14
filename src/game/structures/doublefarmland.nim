import api, structurestypes
proc createPiece(T: typedesc[DoubleFarmland], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "doublefarmland_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, 0, 0, 0, 13, 4, 9, direction)
  if StructurePiece.findCollisionPiece(pieces, r1) == nil:
    let r2 = DoubleFarmland()
    construct(r2, start, genDepth, random, r1, direction)
    result = r2
  else:
    result = nil

proc construct(self: DoubleFarmland) {.impl: "doublefarmland_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.horizPos = -1
  self.isDesert = false
  self.isSavannah = false
  self.isTaiga = false
  self.isAbandoned = false
  self.villagerCount = 0
  self.selector = nil
  self.cropA = BlockID.AIR
  self.cropB = BlockID.AIR
  self.cropC = BlockID.AIR
  self.cropD = BlockID.AIR

proc construct(self: DoubleFarmland, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "doublefarmland_constructV2".} =
  construct(VillagePiece(self), start, genDepth)
  self.cropA = Farmland.selectCrops(random, start)
  self.cropB = Farmland.selectCrops(random, start)
  self.cropC = Farmland.selectCrops(random, start)
  self.cropD = Farmland.selectCrops(random, start)
  self.orientation = direction
  self.boundingBox = box

proc postProcess(self: DoubleFarmland, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "doublefarmland_postProcess".} =
  if not self.villageGround(region, box, 3):
    return true
  self.generateBox(region, box, 0, 1, 0, 12, 4, 8, airBlock, airBlock, false)
  let r1 = region.getBiome(BlockPos(x: (ashr(cast[int32](((cast[uint32](((1 - box.x0) + box.x1)) shr 31) + cast[uint32](((1 - box.x0) + box.x1)))), 1) + box.x0), y: (ashr(cast[int32](((cast[uint32](((1 - box.y0) + box.y1)) shr 31) + cast[uint32](((1 - box.y0) + box.y1)))), 1) + box.y0), z: (ashr(cast[int32](((cast[uint32](((1 - box.z0) + box.z1)) shr 31) + cast[uint32](((1 - box.z0) + box.z1)))), 1) + box.z0)))
  let r2 = r1.isSnowCovered()
  self.generateBox(region, box, 1, 0, 1, 2, 0, 7, makeFullBlock((if not r2: bid(mFarmland) else: bid(mDirt)), 0), makeFullBlock(bid(mFarmland), 0), false)
  self.generateBox(region, box, 4, 0, 1, 5, 0, 7, makeFullBlock((if not r2: bid(mFarmland) else: bid(mDirt)), 0), makeFullBlock(bid(mFarmland), 0), false)
  self.generateBox(region, box, 7, 0, 1, 8, 0, 7, makeFullBlock((if not r2: bid(mFarmland) else: bid(mDirt)), 0), makeFullBlock(bid(mFarmland), 0), false)
  self.generateBox(region, box, 10, 0, 1, 11, 0, 7, makeFullBlock((if not r2: bid(mFarmland) else: bid(mDirt)), 0), makeFullBlock(bid(mFarmland), 0), false)
  self.generateBox(region, box, 0, 0, 0, 0, 0, 8, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 6, 0, 0, 6, 0, 8, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 12, 0, 0, 12, 0, 8, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 1, 0, 0, 11, 0, 0, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 1, 0, 8, 11, 0, 8, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 3, 0, 1, 3, 0, 7, makeFullBlock(bid(mStillWater), 0), makeFullBlock(bid(mStillWater), 0), false)
  self.generateBox(region, box, 9, 0, 1, 9, 0, 7, makeFullBlock(bid(mStillWater), 0), makeFullBlock(bid(mStillWater), 0), false)
  if not r1.isSnowCovered():
    for i in 1'i32 .. 7'i32:
      let r3 = Math.nextInt(random, 2, 7)
      self.placeBlock(region, makeFullBlock(self.cropA, lo8(r3)), 1, 1, i, box)
      let r4 = Math.nextInt(random, 2, 7)
      self.placeBlock(region, makeFullBlock(self.cropA, lo8(r4)), 2, 1, i, box)
      let r5 = Math.nextInt(random, 2, 7)
      self.placeBlock(region, makeFullBlock(self.cropB, lo8(r5)), 4, 1, i, box)
      let r6 = Math.nextInt(random, 2, 7)
      self.placeBlock(region, makeFullBlock(self.cropB, lo8(r6)), 5, 1, i, box)
      let r7 = Math.nextInt(random, 2, 7)
      self.placeBlock(region, makeFullBlock(self.cropC, lo8(r7)), 7, 1, i, box)
      let r8 = Math.nextInt(random, 2, 7)
      self.placeBlock(region, makeFullBlock(self.cropC, lo8(r8)), 8, 1, i, box)
      let r9 = Math.nextInt(random, 2, 7)
      self.placeBlock(region, makeFullBlock(self.cropD, lo8(r9)), 10, 1, i, box)
      let r10 = Math.nextInt(random, 2, 7)
      self.placeBlock(region, makeFullBlock(self.cropD, lo8(r10)), 11, 1, i, box)
  for j in 0'i32 .. 8'i32:
    for k in 0'i32 .. 12'i32:
      self.generateAirColumnUp(region, k, 4, j, box)
      self.fillColumnDown(region, makeFullBlock(bid(mDirt), 0), k, -1, j, box)
  return true

proc addAdditionalSaveData(self: DoubleFarmland, tag: CompoundTag) {.impl: "doublefarmland_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)
  tag.putInt("CA", int32(self.cropA.value))
  tag.putInt("CB", int32(self.cropB.value))
  tag.putInt("CC", int32(self.cropC.value))
  tag.putInt("CD", int32(self.cropD.value))

proc readAdditionalSaveData(self: DoubleFarmland, tag: CompoundTag) {.impl: "doublefarmland_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)
  self.cropA = BlockID(value: lo8(tag.getInt("CA")))
  self.cropB = BlockID(value: lo8(tag.getInt("CB")))
  self.cropC = BlockID(value: lo8(tag.getInt("CC")))
  self.cropD = BlockID(value: lo8(tag.getInt("CD")))

proc destruct(self: DoubleFarmland) {.impl: "doublefarmland_destruct".} =
  discard

proc getType(self: DoubleFarmland): StructurePieceType {.impl: "doublefarmland_getType".} =
  sptDoubleFarmland
