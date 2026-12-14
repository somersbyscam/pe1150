import api, structurestypes
proc construct(self: OceanMonumentDoubleYRoom) {.impl: "oceanmonumentdoubleyroom_construct".} =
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

proc construct(self: OceanMonumentDoubleYRoom, direction: var int32, def: RoomDefinition, random: var Random) {.impl: "oceanmonumentdoubleyroom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 1, 2, 1)

proc postProcess(self: OceanMonumentDoubleYRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentdoubleyroom_postProcess".} =
  if self.roomDefinition.index >= 25:
    self.generateDefaultFloor(region, box, 0, 0, self.roomDefinition.hasOpening[3])
  if self.roomDefinition.connections[1] != nil:
    if self.roomDefinition.connections[1].connections[1] == nil:
      var i = 1'i32
      while true:
        var j = 1'i32
        while true:
          if self.getBlock(region, i, 8, j, box) == OceanMonumentPiece.mFillBlock.id:
            self.placeBlock(region, OceanMonumentPiece.mBaseGray, i, 8, j, box)
          if j >= 6:
            break
          inc j
        if i >= 6:
          break
        inc i
  self.generateBox(region, box, 0, 4, 0, 0, 4, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 7, 4, 0, 7, 4, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 4, 0, 6, 4, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 4, 7, 6, 4, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 2, 4, 1, 2, 4, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 4, 2, 1, 4, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 4, 1, 5, 4, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 4, 2, 6, 4, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 2, 4, 5, 2, 4, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 4, 5, 1, 4, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 4, 5, 5, 4, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 4, 5, 6, 4, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  var k = 1'i32
  var m = self.roomDefinition
  while true:
    if m != nil:
      if m.hasOpening[3]:
        self.generateBox(region, box, 2, k, 0, 2, (k + 2), 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 5, k, 0, 5, (k + 2), 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 3, (k + 2), 0, 4, (k + 2), 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      else:
        self.generateBox(region, box, 0, k, 0, 7, (k + 2), 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 0, (k + 1), 0, 7, (k + 1), 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
      if m.hasOpening[2]:
        self.generateBox(region, box, 2, k, 7, 2, (k + 2), 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 5, k, 7, 5, (k + 2), 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 3, (k + 2), 7, 4, (k + 2), 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      else:
        self.generateBox(region, box, 0, k, 7, 7, (k + 2), 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 0, (k + 1), 7, 7, (k + 1), 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
      if m.hasOpening[4]:
        self.generateBox(region, box, 0, k, 2, 0, (k + 2), 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 0, k, 5, 0, (k + 2), 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 0, (k + 2), 3, 0, (k + 2), 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      else:
        self.generateBox(region, box, 0, k, 0, 0, (k + 2), 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 0, (k + 1), 0, 0, (k + 1), 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
      if m.hasOpening[5]:
        self.generateBox(region, box, 7, k, 2, 7, (k + 2), 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 7, k, 5, 7, (k + 2), 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 7, (k + 2), 3, 7, (k + 2), 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      else:
        self.generateBox(region, box, 7, k, 0, 7, (k + 2), 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 7, (k + 1), 0, 7, (k + 1), 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    if (k + 4) >= 6:
      break
    k = (k + 4)
    m = self.roomDefinition.connections[1]
  return true

proc destruct(self: OceanMonumentDoubleYRoom) {.impl: "oceanmonumentdoubleyroom_destruct".} =
  discard

proc getType(self: OceanMonumentDoubleYRoom): StructurePieceType {.impl: "oceanmonumentdoubleyroom_getType".} =
  sptOceanMonumentDoubleYRoom
