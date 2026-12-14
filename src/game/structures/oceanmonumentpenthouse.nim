import api, structurestypes
proc construct(self: OceanMonumentPenthouse) {.impl: "oceanmonumentpenthouse_construct".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = 0
  self.unk24 = true
  self.roomDefinition = nil
  OceanMonumentPiece.mBaseGray = makeFullBlock(bid(mPrismarine), 0)
  OceanMonumentPiece.mBaseLight = makeFullBlock(bid(mPrismarine), 2)
  OceanMonumentPiece.mBaseBlack = makeFullBlock(bid(mPrismarine), 1)
  OceanMonumentPiece.mDotDeco = makeFullBlock(bid(mPrismarine), 2)
  OceanMonumentPiece.mLampBlock = makeFullBlock(bid(mSeaLantern), 0)
  OceanMonumentPiece.mFillBlock = makeFullBlock(bid(mStillWater), 0)
  self.unk30 = false

proc construct(self: OceanMonumentPenthouse, direction: var int32, box: var BoundingBox) {.impl: "oceanmonumentpenthouse_constructV2".} =
  self.boundingBox = BoundingBox()
  self.genDepth = 1
  self.unk24 = true
  self.roomDefinition = nil
  self.orientation = direction
  self.boundingBox = box
  OceanMonumentPiece.mBaseGray = makeFullBlock(bid(mPrismarine), 0)
  OceanMonumentPiece.mBaseLight = makeFullBlock(bid(mPrismarine), 2)
  OceanMonumentPiece.mBaseBlack = makeFullBlock(bid(mPrismarine), 1)
  OceanMonumentPiece.mDotDeco = makeFullBlock(bid(mPrismarine), 2)
  OceanMonumentPiece.mLampBlock = makeFullBlock(bid(mSeaLantern), 0)
  OceanMonumentPiece.mFillBlock = makeFullBlock(bid(mStillWater), 0)
  self.unk30 = false

proc postProcess(self: OceanMonumentPenthouse, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentpenthouse_postProcess".} =
  self.generateBox(region, box, 2, -1, 2, 11, -1, 11, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, -1, 0, 1, -1, 11, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 12, -1, 0, 13, -1, 11, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 2, -1, 0, 11, -1, 1, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 2, -1, 12, 11, -1, 13, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 0, 0, 0, 0, 0, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 13, 0, 0, 13, 0, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 0, 0, 12, 0, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 0, 13, 12, 0, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  var i = 2'i32
  while true:
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 0, 0, i, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 13, 0, i, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, i, 0, 0, box)
    if (i + 3) >= 12:
      break
    i = (i + 3)
  self.generateBox(region, box, 2, 0, 3, 4, 0, 9, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 9, 0, 3, 11, 0, 9, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 4, 0, 9, 9, 0, 11, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 5, 0, 8, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 8, 0, 8, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 10, 0, 10, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 3, 0, 10, box)
  self.generateBox(region, box, 3, 0, 3, 3, 0, 7, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 10, 0, 3, 10, 0, 7, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 6, 0, 10, 7, 0, 10, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 3, 0, 2, 3, 2, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 3, 0, 5, 3, 2, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 3, 0, 8, 3, 2, 8, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 0, 2, 10, 2, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 0, 5, 10, 2, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 0, 8, 10, 2, 8, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 0, 10, 5, 2, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 8, 0, 10, 8, 2, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, -1, 7, 7, -1, 8, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  for j in 6'i32 .. 7'i32:
    let r1 = self.getWorldY(-1)
    let r2 = region.getDimension2()
    self.placeBlock(region, makeFullBlock((if r1 >= int32(r2.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, -1, 3, box)
    let r3 = self.getWorldY(-1)
    let r4 = region.getDimension2()
    self.placeBlock(region, makeFullBlock((if r3 >= int32(r4.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, -1, 4, box)
  return true

proc postProcessMobsAt(self: OceanMonumentPenthouse, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "oceanmonumentpenthouse_postProcessMobsAt".} =
  if self.unk30:
    return
  let x = float32(self.getWorldX(6, 3))
  let y = float32(self.getWorldY(1))
  let z = float32(self.getWorldZ(6, 3))
  if region.getChunkAt(initBlockPos(Vec3(x: x, y: y, z: z))) != nil:
    self.spawnElder(region, box, 6, 1, 3)
    self.unk30 = true

proc addAdditionalSaveData(self: OceanMonumentPenthouse, tag: CompoundTag) {.impl: "oceanmonumentpenthouse_addAdditionalSaveData".} =
  tag.putBoolean("Elders", self.unk30)

proc readAdditionalSaveData(self: OceanMonumentPenthouse, tag: CompoundTag) {.impl: "oceanmonumentpenthouse_readAdditionalSaveData".} =
  self.unk30 = tag.getBoolean("Elders")

proc destruct(self: OceanMonumentPenthouse) {.impl: "oceanmonumentpenthouse_destruct".} =
  discard

proc getType(self: OceanMonumentPenthouse): StructurePieceType {.impl: "oceanmonumentpenthouse_getType".} =
  sptOceanMonumentPenthouse
