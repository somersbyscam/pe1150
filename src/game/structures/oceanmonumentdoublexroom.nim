import api, structurestypes
proc construct(self: OceanMonumentDoubleXRoom) {.impl: "oceanmonumentdoublexroom_construct".} =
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

proc construct(self: OceanMonumentDoubleXRoom, direction: var int32, def: RoomDefinition, random: var Random) {.impl: "oceanmonumentdoublexroom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 2, 1, 1)

proc postProcess(self: OceanMonumentDoubleXRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentdoublexroom_postProcess".} =
  if self.roomDefinition.index >= 25:
    self.generateDefaultFloor(region, box, 8, 0, self.roomDefinition.connections[5].hasOpening[0])
    self.generateDefaultFloor(region, box, 0, 0, self.roomDefinition.hasOpening[0])
  if self.roomDefinition.connections[1] == nil:
    var i = 1'i32
    while true:
      var j = 1'i32
      while true:
        if self.getBlock(region, i, 4, j, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, i, 4, j, box)
        if j >= 6:
          break
        inc j
      if i >= 7:
        break
      inc i
  if self.roomDefinition.connections[5].connections[1] == nil:
    var k = 8'i32
    while true:
      var m = 1'i32
      while true:
        if self.getBlock(region, k, 4, m, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, k, 4, m, box)
        if m >= 6:
          break
        inc m
      if k >= 14:
        break
      inc k
  self.generateBox(region, box, 0, 3, 0, 0, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 15, 3, 0, 15, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 3, 0, 15, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 3, 7, 14, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 2, 0, 0, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 15, 2, 0, 15, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 1, 2, 0, 15, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 1, 2, 7, 14, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 0, 1, 0, 0, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 15, 1, 0, 15, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 0, 15, 1, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 1, 1, 7, 14, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 1, 0, 10, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 6, 2, 0, 9, 2, 3, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 5, 3, 0, 10, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 2, 3, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 9, 2, 3, box)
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
  if self.roomDefinition.hasOpening[2]:
    var p = 1'i32
    while true:
      let r3 = self.getWorldY(p)
      if r3 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, p, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, p, 7, box)
      let r4 = self.getWorldY(p)
      if r4 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, p, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, p, 7, box)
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
  if self.roomDefinition.connections[5].hasOpening[3]:
    var v7 = 1'i32
    while true:
      let r7 = self.getWorldY(v7)
      if r7 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 11, v7, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 11, v7, 0, box)
      let r8 = self.getWorldY(v7)
      if r8 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, v7, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 12, v7, 0, box)
      if v7 >= 2:
        break
      inc v7
  if self.roomDefinition.connections[5].hasOpening[2]:
    var v8 = 1'i32
    while true:
      let r9 = self.getWorldY(v8)
      if r9 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 11, v8, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 11, v8, 7, box)
      let r10 = self.getWorldY(v8)
      if r10 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, v8, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 12, v8, 7, box)
      if v8 >= 2:
        break
      inc v8
  if self.roomDefinition.connections[5].hasOpening[5]:
    var v9 = 1'i32
    while true:
      let r11 = self.getWorldY(v9)
      if r11 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 15, v9, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 15, v9, 3, box)
      let r12 = self.getWorldY(v9)
      if r12 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 15, v9, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 15, v9, 4, box)
      if v9 >= 2:
        break
      inc v9
  return true

proc destruct(self: OceanMonumentDoubleXRoom) {.impl: "oceanmonumentdoublexroom_destruct".} =
  discard

proc getType(self: OceanMonumentDoubleXRoom): StructurePieceType {.impl: "oceanmonumentdoublexroom_getType".} =
  sptOceanMonumentDoubleXRoom
