import api, structurestypes
proc construct(self: OceanMonumentSimpleTopRoom) {.impl: "oceanmonumentsimpletoproom_construct".} =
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

proc construct(self: OceanMonumentSimpleTopRoom, direction: var int32, def: RoomDefinition, random: var Random) {.impl: "oceanmonumentsimpletoproom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 1, 1, 1)

proc postProcess(self: OceanMonumentSimpleTopRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentsimpletoproom_postProcess".} =
  if self.roomDefinition.index >= 25:
    self.generateDefaultFloor(region, box, 0, 0, self.roomDefinition.hasOpening[0])
  if self.roomDefinition.connections[1] == nil:
    for i in 1'i32 .. 6'i32:
      for j in 1'i32 .. 6'i32:
        if self.getBlock(region, i, 4, j, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, i, 4, j, box)
  for k in 1'i32 .. 6'i32:
    for m in 1'i32 .. 6'i32:
      if (random.genrand_int32() mod 3'u32) != 0:
        let r1 = random.genrand_int32()
        self.generateBox(region, box, k, (int32(lo8((int32(lo8(r1)) and 3)) != 0) or 2), m, k, 3, m, makeFullBlock(bid(mSponge), 1), makeFullBlock(bid(mSponge), 1), false)
  self.generateBox(region, box, 0, 1, 0, 0, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 7, 1, 0, 7, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 0, 6, 1, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 7, 6, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 2, 0, 0, 2, 7, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 7, 2, 0, 7, 2, 7, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 1, 2, 0, 6, 2, 0, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 1, 2, 7, 6, 2, 7, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 0, 3, 0, 0, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 7, 3, 0, 7, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 3, 0, 6, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 3, 7, 6, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 1, 3, 0, 2, 4, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 7, 1, 3, 7, 2, 4, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 3, 1, 0, 4, 2, 0, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  self.generateBox(region, box, 3, 1, 7, 4, 2, 7, OceanMonumentPiece.mBaseBlack, OceanMonumentPiece.mBaseBlack, false)
  if self.roomDefinition.hasOpening[3]:
    for n in 1'i32 .. 2'i32:
      let r2 = self.getWorldY(n)
      let r3 = region.getDimension2()
      self.placeBlock(region, makeFullBlock((if r2 >= int32(r3.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 3, n, 0, box)
      let r4 = self.getWorldY(n)
      let r5 = region.getDimension2()
      self.placeBlock(region, makeFullBlock((if r4 >= int32(r5.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 4, n, 0, box)
  return true

proc destruct(self: OceanMonumentSimpleTopRoom) {.impl: "oceanmonumentsimpletoproom_destruct".} =
  discard

proc getType(self: OceanMonumentSimpleTopRoom): StructurePieceType {.impl: "oceanmonumentsimpletoproom_getType".} =
  sptOceanMonumentSimpleTopRoom
