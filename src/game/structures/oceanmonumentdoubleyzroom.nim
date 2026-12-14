import api, structurestypes
proc construct(self: OceanMonumentDoubleYZRoom) {.impl: "oceanmonumentdoubleyzroom_construct".} =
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

proc construct(self: OceanMonumentDoubleYZRoom, direction: var int32, def: RoomDefinition, random: var Random) {.impl: "oceanmonumentdoubleyzroom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 1, 2, 2)

proc postProcess(self: OceanMonumentDoubleYZRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentdoubleyzroom_postProcess".} =
  if self.roomDefinition.index >= 25:
    self.generateDefaultFloor(region, box, 0, 8, self.roomDefinition.connections[2].hasOpening[0])
    self.generateDefaultFloor(region, box, 0, 0, self.roomDefinition.hasOpening[0])
  if self.roomDefinition.connections[1].connections[1] == nil:
    var i = 1'i32
    while true:
      var j = 1'i32
      while true:
        if self.getBlock(region, i, 8, j, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, i, 8, j, box)
        if j >= 7:
          break
        inc j
      if i >= 6:
        break
      inc i
  if self.roomDefinition.connections[2].connections[1].connections[1] == nil:
    var k = 1'i32
    while true:
      var m = 8'i32
      while true:
        if self.getBlock(region, k, 8, m, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, k, 8, m, box)
        if m >= 14:
          break
        inc m
      if k >= 6:
        break
      inc k
  for n in 1'i32 .. 7'i32:
    self.generateBox(region, box, 0, n, 0, 0, n, 15, (if (n or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (n or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 7, n, 0, 7, n, 15, (if (n or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (n or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 1, n, 0, 6, n, 0, (if (n or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (n or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
    self.generateBox(region, box, 1, n, 15, 6, n, 15, (if (n or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), (if (n or 4) != 6: OceanMonumentPiece.mBaseLight else: OceanMonumentPiece.mBaseGray), false)
  for p in 1'i32 .. 7'i32:
    self.generateBox(region, box, 3, p, 7, 4, p, 8, (if (p or 4) == 6: OceanMonumentPiece.mLampBlock else: OceanMonumentPiece.mBaseBlack), (if (p or 4) == 6: OceanMonumentPiece.mLampBlock else: OceanMonumentPiece.mBaseBlack), false)
  if self.roomDefinition.hasOpening[3]:
    var q = 1'i32
    while true:
      let r1 = self.getWorldY(q)
      if r1 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, q, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, q, 0, box)
      let r2 = self.getWorldY(q)
      if r2 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, q, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, q, 0, box)
      if q >= 2:
        break
      inc q
  if self.roomDefinition.hasOpening[5]:
    var v7 = 1'i32
    while true:
      let r3 = self.getWorldY(v7)
      if r3 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v7, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v7, 3, box)
      let r4 = self.getWorldY(v7)
      if r4 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v7, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v7, 4, box)
      if v7 >= 2:
        break
      inc v7
  if self.roomDefinition.hasOpening[4]:
    var v8 = 1'i32
    while true:
      let r5 = self.getWorldY(v8)
      if r5 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v8, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v8, 3, box)
      let r6 = self.getWorldY(v8)
      if r6 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v8, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v8, 4, box)
      if v8 >= 2:
        break
      inc v8
  if self.roomDefinition.connections[2].hasOpening[2]:
    var v9 = 1'i32
    while true:
      let r7 = self.getWorldY(v9)
      if r7 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, v9, 15, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, v9, 15, box)
      let r8 = self.getWorldY(v9)
      if r8 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, v9, 15, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, v9, 15, box)
      if v9 >= 2:
        break
      inc v9
  if self.roomDefinition.connections[2].hasOpening[4]:
    var v10 = 1'i32
    while true:
      let r9 = self.getWorldY(v10)
      if r9 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v10, 11, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v10, 11, box)
      let r10 = self.getWorldY(v10)
      if r10 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v10, 12, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v10, 12, box)
      if v10 >= 2:
        break
      inc v10
  if self.roomDefinition.connections[2].hasOpening[5]:
    var v11 = 1'i32
    while true:
      let r11 = self.getWorldY(v11)
      if r11 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v11, 11, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v11, 11, box)
      let r12 = self.getWorldY(v11)
      if r12 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v11, 12, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v11, 12, box)
      if v11 >= 2:
        break
      inc v11
  if self.roomDefinition.connections[1].hasOpening[3]:
    var v12 = 5'i32
    while true:
      let r13 = self.getWorldY(v12)
      if r13 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, v12, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, v12, 0, box)
      let r14 = self.getWorldY(v12)
      if r14 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, v12, 0, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, v12, 0, box)
      if v12 >= 6:
        break
      inc v12
  if self.roomDefinition.connections[1].hasOpening[5]:
    var v13 = 5'i32
    while true:
      let r15 = self.getWorldY(v13)
      if r15 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v13, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v13, 3, box)
      let r16 = self.getWorldY(v13)
      if r16 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v13, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v13, 4, box)
      if v13 >= 6:
        break
      inc v13
    self.generateBox(region, box, 5, 4, 2, 6, 4, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 6, 1, 2, 6, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 6, 1, 5, 6, 3, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  if self.roomDefinition.connections[1].hasOpening[4]:
    var v14 = 5'i32
    while true:
      let r17 = self.getWorldY(v14)
      if r17 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v14, 3, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v14, 3, box)
      let r18 = self.getWorldY(v14)
      if r18 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v14, 4, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v14, 4, box)
      if v14 >= 6:
        break
      inc v14
    self.generateBox(region, box, 1, 4, 2, 2, 4, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 1, 1, 2, 1, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 1, 1, 5, 1, 3, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  if self.roomDefinition.connections[2].connections[1].hasOpening[2]:
    var v15 = 5'i32
    while true:
      let r19 = self.getWorldY(v15)
      if r19 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 3, v15, 15, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 3, v15, 15, box)
      let r20 = self.getWorldY(v15)
      if r20 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 4, v15, 15, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 4, v15, 15, box)
      if v15 >= 6:
        break
      inc v15
  if self.roomDefinition.connections[2].connections[1].hasOpening[4]:
    var v16 = 5'i32
    while true:
      let r21 = self.getWorldY(v16)
      if r21 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v16, 11, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v16, 11, box)
      let r22 = self.getWorldY(v16)
      if r22 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 0, v16, 12, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 0, v16, 12, box)
      if v16 >= 6:
        break
      inc v16
    self.generateBox(region, box, 1, 4, 10, 2, 4, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 1, 1, 10, 1, 3, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 1, 1, 13, 1, 3, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  if self.roomDefinition.connections[2].connections[1].hasOpening[5]:
    var v17 = 5'i32
    while true:
      let r23 = self.getWorldY(v17)
      if r23 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v17, 11, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v17, 11, box)
      let r24 = self.getWorldY(v17)
      if r24 >= int32(region.getDimension2().seaLevel):
        self.placeBlock(region, makeFullBlock(bid(mAir), 0), 7, v17, 12, box)
      else:
        self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0), 7, v17, 12, box)
      if v17 >= 6:
        break
      inc v17
    self.generateBox(region, box, 5, 4, 10, 6, 4, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 6, 1, 10, 6, 3, 10, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 6, 1, 13, 6, 3, 13, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  return true

proc destruct(self: OceanMonumentDoubleYZRoom) {.impl: "oceanmonumentdoubleyzroom_destruct".} =
  discard

proc getType(self: OceanMonumentDoubleYZRoom): StructurePieceType {.impl: "oceanmonumentdoubleyzroom_getType".} =
  sptOceanMonumentDoubleYZRoom
