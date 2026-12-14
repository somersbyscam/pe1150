import api, structurestypes
proc construct(self: OceanMonumentCoreRoom) {.impl: "oceanmonumentcoreroom_construct".} =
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

proc construct(self: OceanMonumentCoreRoom, direction: var int32, def: RoomDefinition, random: var Random) {.impl: "oceanmonumentcoreroom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 2, 2, 2)

proc postProcess(self: OceanMonumentCoreRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentcoreroom_postProcess".} =
  for i in 1'i32 .. 14'i32:
    for j in 0'i32 .. 14'i32:
      if self.getBlock(region, i, 8, j, box) == OceanMonumentPiece.mFillBlock.id:
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, i, 8, j, box)
  self.generateBox(region, box, 0, 7, 0, 0, 7, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 15, 7, 0, 15, 7, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 7, 0, 15, 7, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 7, 15, 14, 7, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  for k in 1'i32 .. 6'i32:
    self.generateBox(region, box, 0, k, 0, 0, k, 1, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 0, k, 6, 0, k, 9, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 0, k, 14, 0, k, 15, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 15, k, 0, 15, k, 1, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 15, k, 6, 15, k, 9, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 15, k, 14, 15, k, 15, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 1, k, 0, 1, k, 0, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 6, k, 0, 9, k, 0, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 14, k, 0, 14, k, 0, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 1, k, 15, 14, k, 15, (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (k or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
  self.generateBox(region, box, 6, 3, 6, 9, 6, 9, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 7, 4, 7, 8, 5, 8, makeFullBlock(bid(mGoldBlock), 0), makeFullBlock(bid(mGoldBlock), 0), false)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 3, 6, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 3, 9, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 9, 3, 6, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 9, 3, 9, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 6, 6, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 6, 9, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 9, 6, 6, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 9, 6, 9, box)
  self.generateBox(region, box, 5, 1, 6, 5, 2, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 1, 9, 5, 2, 9, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 1, 6, 10, 2, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 1, 9, 10, 2, 9, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 1, 5, 6, 2, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 9, 1, 5, 9, 2, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 1, 10, 6, 2, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 9, 1, 10, 9, 2, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 2, 5, 5, 6, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 2, 10, 5, 6, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 2, 5, 10, 6, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 2, 10, 10, 6, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 7, 1, 5, 7, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 7, 1, 10, 7, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 7, 9, 5, 7, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 7, 9, 10, 7, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 7, 5, 6, 7, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 7, 10, 6, 7, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 9, 7, 5, 14, 7, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 9, 7, 10, 14, 7, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 2, 1, 2, 2, 1, 3, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 3, 1, 2, 3, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 13, 1, 2, 13, 1, 3, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 12, 1, 2, 12, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 2, 1, 12, 2, 1, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 3, 1, 13, 3, 1, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 13, 1, 12, 13, 1, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 12, 1, 13, 12, 1, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  return true

proc destruct(self: OceanMonumentCoreRoom) {.impl: "oceanmonumentcoreroom_destruct".} =
  discard

proc getType(self: OceanMonumentCoreRoom): StructurePieceType {.impl: "oceanmonumentcoreroom_getType".} =
  sptOceanMonumentCoreRoom
