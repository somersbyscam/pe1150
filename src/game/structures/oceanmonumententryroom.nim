import api, structurestypes
proc construct(self: OceanMonumentEntryRoom) {.impl: "oceanmonumententryroom_construct".} =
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

proc construct(self: OceanMonumentEntryRoom, direction: var int32, def: RoomDefinition) {.impl: "oceanmonumententryroom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 1, 1, 1)

proc postProcess(self: OceanMonumentEntryRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumententryroom_postProcess".} =
  self.generateBox(region, box, 0, 3, 0, 2, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 3, 0, 7, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 2, 0, 1, 2, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 2, 0, 7, 2, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 1, 0, 0, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 7, 1, 0, 7, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 1, 7, 7, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 0, 2, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 1, 0, 6, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  if self.roomDefinition.hasOpening[2]:
    for i in 1'i32 .. 2'i32:
      let r1 = self.getWorldY(i)
      let r2 = region.getDimension2()
      self.placeBlock(region, makeFullBlock((if r1 >= int32(r2.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 3, i, 7, box)
      let r3 = self.getWorldY(i)
      let r4 = region.getDimension2()
      self.placeBlock(region, makeFullBlock((if r3 >= int32(r4.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 4, i, 7, box)
  if self.roomDefinition.hasOpening[4]:
    for j in 1'i32 .. 2'i32:
      for k in 0'i32 .. 1'i32:
        let r5 = self.getWorldY(j)
        let r6 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), k, j, 3, box)
        let r7 = self.getWorldY(j)
        let r8 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r7 >= int32(r8.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), k, j, 4, box)
  if self.roomDefinition.hasOpening[5]:
    for m in 1'i32 .. 2'i32:
      for n in 6'i32 .. 7'i32:
        let r9 = self.getWorldY(m)
        let r10 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r9 >= int32(r10.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), n, m, 3, box)
        let r11 = self.getWorldY(m)
        let r12 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r11 >= int32(r12.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), n, m, 4, box)
  return true

proc destruct(self: OceanMonumentEntryRoom) {.impl: "oceanmonumententryroom_destruct".} =
  discard

proc getType(self: OceanMonumentEntryRoom): StructurePieceType {.impl: "oceanmonumententryroom_getType".} =
  sptOceanMonumentEntryRoom
