import api, structurestypes
proc createPiece(T: typedesc[Farmland], start: StartPiece, pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32, genDepth: int32): StructurePiece {.impl: "farmland_createPiece".} =
  let r1 = BoundingBox.orientBox(x, y, z, 0, 0, 0, 7, 4, 9, direction)
  if StructurePiece.findCollisionPiece(pieces, r1) == nil:
    let r2 = Farmland()
    construct(r2, start, genDepth, random, r1, direction)
    result = r2
  else:
    result = nil

proc selectCrops(T: typedesc[Farmland], random: var Random, start: StartPiece): BlockID {.impl: "farmland_selectCrops".} =
  if random.genrand_int32() mod 3 != 1:
    return bid(mWheatCrop)
  let p = start.getLocatorPosition()
  let h = (cast[uint32](p.y *% 0xef88b +% p.x *% 0x88f9fa +% p.z) shr 3) mod 3
  if h == 1: bid(mBeetrootCrop)
  elif h == 0: bid(mPotatoCrop)
  else: bid(mCarrotCrop)

proc construct(self: Farmland) {.impl: "farmland_construct".} =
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

proc construct(self: Farmland, start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "farmland_constructV2".} =
  construct(VillagePiece(self), start, genDepth)
  self.cropA = Farmland.selectCrops(random, start)
  self.cropB = Farmland.selectCrops(random, start)
  self.orientation = direction
  self.boundingBox = box

proc postProcess(self: Farmland, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "farmland_postProcess".} =
  if not self.villageGround(region, box, 3):
    return true
  let r1 = region.getBiome(BlockPos(x: (ashr(cast[int32](((cast[uint32](((1 - box.x0) + box.x1)) shr 31) + cast[uint32](((1 - box.x0) + box.x1)))), 1) + box.x0), y: (ashr(cast[int32](((cast[uint32](((1 - box.y0) + box.y1)) shr 31) + cast[uint32](((1 - box.y0) + box.y1)))), 1) + box.y0), z: (ashr(cast[int32](((cast[uint32](((1 - box.z0) + box.z1)) shr 31) + cast[uint32](((1 - box.z0) + box.z1)))), 1) + box.z0)))
  let r2 = r1.isSnowCovered()
  self.generateBox(region, box, 0, 1, 0, 6, 4, 8, airBlock, airBlock, false)
  self.generateBox(region, box, 1, 0, 1, 2, 0, 7, makeFullBlock((if not r2: bid(mFarmland) else: bid(mDirt)), 0), makeFullBlock(bid(mFarmland), 0), false)
  self.generateBox(region, box, 4, 0, 1, 5, 0, 7, makeFullBlock((if not r2: bid(mFarmland) else: bid(mDirt)), 0), makeFullBlock(bid(mFarmland), 0), false)
  self.generateBox(region, box, 0, 0, 0, 0, 0, 8, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 6, 0, 0, 6, 0, 8, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 1, 0, 0, 5, 0, 0, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 1, 0, 8, 5, 0, 8, makeFullBlock(bid(mLog), 0), makeFullBlock(bid(mLog), 0), false)
  self.generateBox(region, box, 3, 0, 1, 3, 0, 7, makeFullBlock(bid(mStillWater), 0), makeFullBlock(bid(mStillWater), 0), false)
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
  for j in 0'i32 .. 8'i32:
    for k in 0'i32 .. 6'i32:
      self.generateAirColumnUp(region, k, 4, j, box)
      self.fillColumnDown(region, makeFullBlock(bid(mDirt), 0), k, -1, j, box)
  return true

proc addAdditionalSaveData(self: Farmland, tag: CompoundTag) {.impl: "farmland_addAdditionalSaveData".} =
  VillagePiece_addAdditionalSaveData(self, tag)
  tag.putInt("CA", int32(self.cropA.value))
  tag.putInt("CB", int32(self.cropB.value))

proc readAdditionalSaveData(self: Farmland, tag: CompoundTag) {.impl: "farmland_readAdditionalSaveData".} =
  VillagePiece_readAdditionalSaveData(self, tag)
  self.cropA = BlockID(value: lo8(tag.getInt("CA")))
  self.cropB = BlockID(value: lo8(tag.getInt("CB")))

proc destruct(self: Farmland) {.impl: "farmland_destruct".} =
  discard

proc getType(self: Farmland): StructurePieceType {.impl: "farmland_getType".} =
  sptFarmland
