import api, structurestypes
proc construct(self: OceanMonumentDoubleZRoom) {.impl: "oceanmonumentdoublezroom_construct".} =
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

proc construct(self: OceanMonumentDoubleZRoom, direction: var int32, def: RoomDefinition, random: var Random) {.impl: "oceanmonumentdoublezroom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 1, 1, 2)

proc postProcess(self: OceanMonumentDoubleZRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentdoublezroom_postProcess".} =
  if self.roomDefinition.index >= 25:
    self.generateDefaultFloor(region, box, 0, 8, self.roomDefinition.connections[2].hasOpening[0])
    self.generateDefaultFloor(region, box, 0, 0, self.roomDefinition.hasOpening[0])
  if self.roomDefinition.connections[1] == nil:
    var i = 1'i32
    while true:
      var j = 1'i32
      while true:
        if self.getBlock(region, i, 4, j, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, i, 4, j, box)
        if j >= 7:
          break
        inc j
      if i >= 6:
        break
      inc i
  if self.roomDefinition.connections[2].connections[1] == nil:
    var k = 1'i32
    while true:
      var m = 8'i32
      while true:
        if self.getBlock(region, k, 4, m, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, k, 4, m, box)
        if m >= 14:
          break
        inc m
      if k >= 6:
        break
      inc k
  self.generateBox(region, box, 0, 3, 0, 0, 3, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 7, 3, 0, 7, 3, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 3, 0, 7, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 3, 15, 6, 3, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 2, 0, 0, 2, 15, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 7, 2, 0, 7, 2, 15, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 1, 2, 0, 7, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 1, 2, 15, 6, 2, 15, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 0, 1, 0, 0, 1, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 7, 1, 0, 7, 1, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 0, 7, 1, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 15, 6, 1, 15, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 1, 1, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 1, 1, 6, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 3, 1, 1, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 3, 1, 6, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 13, 1, 1, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 1, 13, 6, 1, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 3, 13, 1, 3, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 3, 13, 6, 3, 14, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 2, 1, 6, 2, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 1, 6, 5, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 2, 1, 9, 2, 3, 9, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 1, 9, 5, 3, 9, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 3, 2, 6, 4, 2, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 3, 2, 9, 4, 2, 9, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 2, 2, 7, 2, 2, 8, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 2, 7, 5, 2, 8, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 2, 2, 5, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 5, 2, 5, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 2, 2, 10, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 5, 2, 10, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 2, 3, 5, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 5, 3, 5, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 2, 3, 10, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 5, 3, 10, box)
  if self.roomDefinition.hasOpening[3]:
    var n = 1'i32
    while true:
      let r1 = self.getWorldY(n)
      if r1 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, n, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, n, 0, box)
      let r2 = self.getWorldY(n)
      if r2 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, n, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, n, 0, box)
      if n >= 2:
        break
      inc n
  if self.roomDefinition.hasOpening[5]:
    var p = 1'i32
    while true:
      let r3 = self.getWorldY(p)
      if r3 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, p, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, p, 3, box)
      let r4 = self.getWorldY(p)
      if r4 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, p, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, p, 4, box)
      if p >= 2:
        break
      inc p
  if self.roomDefinition.hasOpening[4]:
    var q = 1'i32
    while true:
      let r5 = self.getWorldY(q)
      if r5 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, q, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, q, 3, box)
      let r6 = self.getWorldY(q)
      if r6 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, q, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, q, 4, box)
      if q >= 2:
        break
      inc q
  if self.roomDefinition.connections[2].hasOpening[2]:
    var v7 = 1'i32
    while true:
      let r7 = self.getWorldY(v7)
      if r7 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, v7, 15, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, v7, 15, box)
      let r8 = self.getWorldY(v7)
      if r8 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, v7, 15, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, v7, 15, box)
      if v7 >= 2:
        break
      inc v7
  if self.roomDefinition.connections[2].hasOpening[4]:
    var v8 = 1'i32
    while true:
      let r9 = self.getWorldY(v8)
      if r9 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v8, 11, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v8, 11, box)
      let r10 = self.getWorldY(v8)
      if r10 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v8, 12, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v8, 12, box)
      if v8 >= 2:
        break
      inc v8
  if self.roomDefinition.connections[2].hasOpening[5]:
    var v9 = 1'i32
    while true:
      let r11 = self.getWorldY(v9)
      if r11 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v9, 11, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v9, 11, box)
      let r12 = self.getWorldY(v9)
      if r12 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v9, 12, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v9, 12, box)
      if v9 >= 2:
        break
      inc v9
  return true

proc destruct(self: OceanMonumentDoubleZRoom) {.impl: "oceanmonumentdoublezroom_destruct".} =
  discard

proc getType(self: OceanMonumentDoubleZRoom): StructurePieceType {.impl: "oceanmonumentdoublezroom_getType".} =
  sptOceanMonumentDoubleZRoom
