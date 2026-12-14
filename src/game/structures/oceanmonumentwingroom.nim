import api, structurestypes
proc construct(self: OceanMonumentWingRoom) {.impl: "oceanmonumentwingroom_construct".} =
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
  self.unk34 = false
  self.isRightWing = false

proc construct(self: OceanMonumentWingRoom, direction: var int32, box: var BoundingBox, design: int32, isRightWing: bool) {.impl: "oceanmonumentwingroom_constructV2".} =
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
  self.unk34 = false
  self.mainDesign = (design and 1)
  self.isRightWing = isRightWing

proc postProcess(self: OceanMonumentWingRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentwingroom_postProcess".} =
  if self.mainDesign == 1:
    self.generateBox(region, box, 9, 3, 18, 13, 3, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 9, 0, 18, 9, 2, 18, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 13, 0, 18, 13, 2, 18, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 9, 6, 20, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 9, 5, 20, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 9, 4, 20, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 13, 6, 20, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 13, 5, 20, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 13, 4, 20, box)
    self.generateBox(region, box, 7, 3, 7, 15, 3, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    var i = 2'i32
    var j = 10'i32
    while true:
      self.generateBox(region, box, j, 0, 10, j, 6, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      self.generateBox(region, box, j, 0, 12, j, 6, 12, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      self.placeBlock(region, OceanMonumentPiece.mLampBlock, j, 0, 10, box)
      self.placeBlock(region, OceanMonumentPiece.mLampBlock, j, 0, 12, box)
      self.placeBlock(region, OceanMonumentPiece.mLampBlock, j, 4, 10, box)
      self.placeBlock(region, OceanMonumentPiece.mLampBlock, j, 4, 12, box)
      if (i - 1) == 0:
        break
      dec i
      j = 12
    self.generateBox(region, box, 8, 0, 7, 8, 2, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 8, 0, 14, 8, 2, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 14, 0, 7, 14, 2, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 14, 0, 14, 14, 2, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 8, 3, 8, 8, 3, 13, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
    self.generateBox(region, box, 14, 3, 8, 14, 3, 13, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  else:
    if self.mainDesign != 0:
      return true
    self.generateBox(region, box, 10, 3, 20, 12, 3, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 9, 2, 19, 13, 2, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 8, 1, 18, 14, 1, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 7, 0, 17, 15, 0, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 7, 0, 6, 15, 0, 16, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 6, 0, 6, 6, 3, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 16, 0, 6, 16, 3, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 7, 1, 7, 7, 1, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 15, 1, 7, 15, 1, 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 7, 1, 6, 9, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 13, 1, 6, 15, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 8, 1, 7, 9, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 13, 1, 7, 14, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 9, 0, 5, 13, 0, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 10, 0, 7, 12, 0, 7, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
    self.generateBox(region, box, 8, 0, 10, 8, 0, 12, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
    self.generateBox(region, box, 14, 0, 10, 14, 0, 12, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 3, 18, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 16, 3, 18, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 3, 15, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 16, 3, 15, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 3, 12, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 16, 3, 12, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 3, 9, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 16, 3, 9, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 10, 0, 10, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 12, 0, 10, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 10, 0, 12, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 12, 0, 12, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 8, 3, 6, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 14, 3, 6, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 4, 2, 4, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 4, 1, 4, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 4, 0, 4, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 18, 2, 4, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 18, 1, 4, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 18, 0, 4, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 4, 2, 18, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 4, 1, 18, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 4, 0, 18, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 18, 2, 18, box)
    self.placeBlock(region, OceanMonumentPiece.mLampBlock, 18, 1, 18, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 18, 0, 18, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 9, 7, 20, box)
    self.placeBlock(region, OceanMonumentPiece.mBaseLight, 13, 7, 20, box)
    self.generateBox(region, box, 6, 0, 21, 7, 4, 21, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 15, 0, 21, 16, 4, 21, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  return true

proc postProcessMobsAt(self: OceanMonumentWingRoom, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "oceanmonumentwingroom_postProcessMobsAt".} =
  if self.unk34:
    return
  let localX = if self.isRightWing: 0x10'i32 else: 6'i32
  let x = float32(self.getWorldX(localX, 6))
  let y = float32(self.getWorldY(1))
  let z = float32(self.getWorldZ(localX, 6))
  if region.getChunkAt(initBlockPos(Vec3(x: x, y: y, z: z))) != nil:
    self.spawnElder(region, box, localX, 1, 6)
    self.unk34 = true

proc addAdditionalSaveData(self: OceanMonumentWingRoom, tag: CompoundTag) {.impl: "oceanmonumentwingroom_addAdditionalSaveData".} =
  tag.putBoolean("Elders", self.unk34)

proc readAdditionalSaveData(self: OceanMonumentWingRoom, tag: CompoundTag) {.impl: "oceanmonumentwingroom_readAdditionalSaveData".} =
  self.unk34 = tag.getBoolean("Elders")

proc destruct(self: OceanMonumentWingRoom) {.impl: "oceanmonumentwingroom_destruct".} =
  discard

proc getType(self: OceanMonumentWingRoom): StructurePieceType {.impl: "oceanmonumentwingroom_getType".} =
  sptOceanMonumentWingRoom
