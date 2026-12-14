import api, structurestypes
proc construct(self: OceanMonumentDoubleXYRoom) {.impl: "oceanmonumentdoublexyroom_construct".} =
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

proc construct(self: OceanMonumentDoubleXYRoom, direction: var int32, def: RoomDefinition, random: var Random) {.impl: "oceanmonumentdoublexyroom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 2, 2, 1)

proc postProcess(self: OceanMonumentDoubleXYRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentdoublexyroom_postProcess".} =
  if self.roomDefinition.index >= 25:
    self.generateDefaultFloor(region, box, 8, 0, self.roomDefinition.connections[5].hasOpening[0])
    self.generateDefaultFloor(region, box, 0, 0, self.roomDefinition.hasOpening[0])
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
      if i >= 7:
        break
      inc i
  if self.roomDefinition.connections[5].connections[1].connections[1] == nil:
    var k = 8'i32
    while true:
      var m = 1'i32
      while true:
        if self.getBlock(region, k, 8, m, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, k, 8, m, box)
        if m >= 6:
          break
        inc m
      if k >= 14:
        break
      inc k
  for n in 1'i32 .. 7'i32:
    self.generateBox(region, box, 0, n, 0, 0, n, 7, (if (n or 4) == 6: OceanMonumentPiece.mBaseGray else: OceanMonumentPiece.mBaseLight), (if (n or 4) == 6: OceanMonumentPiece.mBaseGray else: OceanMonumentPiece.mBaseLight), false)
    self.generateBox(region, box, 15, n, 0, 15, n, 7, (if (n or 4) == 6: OceanMonumentPiece.mBaseGray else: OceanMonumentPiece.mBaseLight), (if (n or 4) == 6: OceanMonumentPiece.mBaseGray else: OceanMonumentPiece.mBaseLight), false)
    self.generateBox(region, box, 1, n, 0, 15, n, 0, (if (n or 4) == 6: OceanMonumentPiece.mBaseGray else: OceanMonumentPiece.mBaseLight), (if (n or 4) == 6: OceanMonumentPiece.mBaseGray else: OceanMonumentPiece.mBaseLight), false)
    self.generateBox(region, box, 1, n, 7, 14, n, 7, (if (n or 4) == 6: OceanMonumentPiece.mBaseGray else: OceanMonumentPiece.mBaseLight), (if (n or 4) == 6: OceanMonumentPiece.mBaseGray else: OceanMonumentPiece.mBaseLight), false)
  self.generateBox(region, box, 2, 1, 3, 2, 7, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 3, 1, 2, 4, 7, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 3, 1, 5, 4, 7, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 13, 1, 3, 13, 7, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 11, 1, 2, 12, 7, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 11, 1, 5, 12, 7, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 1, 3, 5, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 1, 3, 10, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 7, 2, 10, 7, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 5, 2, 5, 7, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 5, 2, 10, 7, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 5, 5, 5, 7, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 10, 5, 5, 10, 7, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 6, 6, 2, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 9, 6, 2, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 6, 6, 5, box)
  self.placeBlock(region, OceanMonumentPiece.mBaseLight, 9, 6, 5, box)
  self.generateBox(region, box, 5, 4, 3, 6, 4, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 9, 4, 3, 10, 4, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 5, 4, 2, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 5, 4, 5, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 10, 4, 2, box)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 10, 4, 5, box)
  if self.roomDefinition.hasOpening[3]:
    var p = 1'i32
    while true:
      let r1 = self.getWorldY(p)
      if r1 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, p, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, p, 0, box)
      let r2 = self.getWorldY(p)
      if r2 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, p, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, p, 0, box)
      if p >= 2:
        break
      inc p
  if self.roomDefinition.hasOpening[2]:
    var q = 1'i32
    while true:
      let r3 = self.getWorldY(q)
      if r3 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, q, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, q, 7, box)
      let r4 = self.getWorldY(q)
      if r4 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, q, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, q, 7, box)
      if q >= 2:
        break
      inc q
  if self.roomDefinition.hasOpening[4]:
    var v7 = 1'i32
    while true:
      let r5 = self.getWorldY(v7)
      if r5 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v7, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v7, 3, box)
      let r6 = self.getWorldY(v7)
      if r6 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v7, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v7, 4, box)
      if v7 >= 2:
        break
      inc v7
  if self.roomDefinition.connections[5].hasOpening[3]:
    var v8 = 1'i32
    while true:
      let r7 = self.getWorldY(v8)
      if r7 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 11, v8, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 11, v8, 0, box)
      let r8 = self.getWorldY(v8)
      if r8 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, v8, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 12, v8, 0, box)
      if v8 >= 2:
        break
      inc v8
  if self.roomDefinition.connections[5].hasOpening[2]:
    var v9 = 1'i32
    while true:
      let r9 = self.getWorldY(v9)
      if r9 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 11, v9, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 11, v9, 7, box)
      let r10 = self.getWorldY(v9)
      if r10 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, v9, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 12, v9, 7, box)
      if v9 >= 2:
        break
      inc v9
  if self.roomDefinition.connections[5].hasOpening[5]:
    var v10 = 1'i32
    while true:
      let r11 = self.getWorldY(v10)
      if r11 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 15, v10, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 15, v10, 3, box)
      let r12 = self.getWorldY(v10)
      if r12 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 15, v10, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 15, v10, 4, box)
      if v10 >= 2:
        break
      inc v10
  if self.roomDefinition.connections[1].hasOpening[3]:
    var v11 = 5'i32
    while true:
      let r13 = self.getWorldY(v11)
      if r13 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, v11, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, v11, 0, box)
      let r14 = self.getWorldY(v11)
      if r14 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, v11, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, v11, 0, box)
      if v11 >= 6:
        break
      inc v11
  if self.roomDefinition.connections[1].hasOpening[2]:
    var v12 = 5'i32
    while true:
      let r15 = self.getWorldY(v12)
      if r15 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, v12, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, v12, 7, box)
      let r16 = self.getWorldY(v12)
      if r16 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, v12, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, v12, 7, box)
      if v12 >= 6:
        break
      inc v12
  if self.roomDefinition.connections[1].hasOpening[4]:
    var v13 = 5'i32
    while true:
      let r17 = self.getWorldY(v13)
      if r17 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v13, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v13, 3, box)
      let r18 = self.getWorldY(v13)
      if r18 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v13, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v13, 4, box)
      if v13 >= 6:
        break
      inc v13
  if self.roomDefinition.connections[5].connections[1].hasOpening[3]:
    var v14 = 5'i32
    while true:
      let r19 = self.getWorldY(v14)
      if r19 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 11, v14, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 11, v14, 0, box)
      let r20 = self.getWorldY(v14)
      if r20 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, v14, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 12, v14, 0, box)
      if v14 >= 6:
        break
      inc v14
  if self.roomDefinition.connections[5].connections[1].hasOpening[2]:
    var v15 = 5'i32
    while true:
      let r21 = self.getWorldY(v15)
      if r21 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 11, v15, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 11, v15, 7, box)
      let r22 = self.getWorldY(v15)
      if r22 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, v15, 7, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 12, v15, 7, box)
      if v15 >= 6:
        break
      inc v15
  if self.roomDefinition.connections[5].connections[1].hasOpening[5]:
    var v16 = 5'i32
    while true:
      let r23 = self.getWorldY(v16)
      if r23 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 15, v16, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 15, v16, 3, box)
      let r24 = self.getWorldY(v16)
      if r24 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 15, v16, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 15, v16, 4, box)
      if v16 >= 6:
        break
      inc v16
  return true

proc destruct(self: OceanMonumentDoubleXYRoom) {.impl: "oceanmonumentdoublexyroom_destruct".} =
  discard

proc getType(self: OceanMonumentDoubleXYRoom): StructurePieceType {.impl: "oceanmonumentdoublexyroom_getType".} =
  sptOceanMonumentDoubleXYRoom
