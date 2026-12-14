import api, structurestypes
proc construct(self: OceanMonumentSimpleRoom) {.impl: "oceanmonumentsimpleroom_construct".} =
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

proc construct(self: OceanMonumentSimpleRoom, direction: var int32, def: RoomDefinition, random: var Random) {.impl: "oceanmonumentsimpleroom_constructV2".} =
  construct(OceanMonumentPiece(self), 1, direction, def, 1, 1, 1)
  self.mainDesign = int32((random.genrand_int32() mod 3'u32))

proc postProcess(self: OceanMonumentSimpleRoom, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "oceanmonumentsimpleroom_postProcess".} =
  if self.roomDefinition.index >= 25:
    self.generateDefaultFloor(region, box, 0, 0, self.roomDefinition.hasOpening[0])
  if self.roomDefinition.connections[1] == nil:
    for i in 1'i32 .. 6'i32:
      for j in 1'i32 .. 6'i32:
        if self.getBlock(region, i, 4, j, box) == OceanMonumentPiece.mFillBlock.id:
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, i, 4, j, box)
  if self.mainDesign != 0:
    if (random.genrand_int32() and 134217728'u32) != 0:
      var openings = 0'i32
      for i in 0 ..< 6:
        if self.roomDefinition.hasOpening[i]:
          inc openings
      let manyOpenings = not (self.roomDefinition.hasOpening[0] or self.roomDefinition.hasOpening[1]) and openings > 1
      if self.mainDesign != 2:
        if self.mainDesign == 1:
          self.generateBox(region, box, 2, 1, 2, 2, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 2, 1, 5, 2, 3, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 5, 1, 5, 5, 3, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 5, 1, 2, 5, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 2, 2, 2, box)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 2, 2, 5, box)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 5, 2, 5, box)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 5, 2, 2, box)
          self.generateBox(region, box, 0, 1, 0, 1, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 0, 1, 1, 0, 3, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 0, 1, 7, 1, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 0, 1, 6, 0, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 6, 1, 7, 7, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 7, 1, 6, 7, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 6, 1, 0, 7, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 7, 1, 1, 7, 3, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, 1, 2, 0, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, 0, 2, 1, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, 1, 2, 7, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, 0, 2, 6, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, 6, 2, 7, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, 7, 2, 6, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, 6, 2, 0, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseGray, 7, 2, 1, box)
          if not self.roomDefinition.hasOpening[3]:
            self.generateBox(region, box, 1, 3, 0, 6, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 1, 2, 0, 6, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 1, 1, 0, 6, 1, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          if not self.roomDefinition.hasOpening[2]:
            self.generateBox(region, box, 1, 3, 7, 6, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 1, 2, 7, 6, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 1, 1, 7, 6, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          if not self.roomDefinition.hasOpening[4]:
            self.generateBox(region, box, 0, 3, 1, 0, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 0, 2, 1, 0, 2, 6, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 0, 1, 1, 0, 1, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          if self.roomDefinition.hasOpening[5]:
            if not manyOpenings:
              return true
          else:
            self.generateBox(region, box, 7, 3, 1, 7, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 7, 2, 1, 7, 2, 6, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 7, 1, 1, 7, 1, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            if not manyOpenings:
              return true
        else:
          if self.mainDesign != 0:
            if not manyOpenings:
              return true
          else:
            self.generateBox(region, box, 0, 1, 0, 2, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 0, 3, 0, 2, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 0, 2, 0, 0, 2, 2, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 1, 2, 0, 2, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.placeBlock(region, OceanMonumentPiece.mLampBlock, 1, 2, 1, box)
            self.generateBox(region, box, 5, 1, 0, 7, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 5, 3, 0, 7, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 7, 2, 0, 7, 2, 2, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 5, 2, 0, 6, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 2, 1, box)
            self.generateBox(region, box, 0, 1, 5, 2, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 0, 3, 5, 2, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 0, 2, 5, 0, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 1, 2, 7, 2, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.placeBlock(region, OceanMonumentPiece.mLampBlock, 1, 2, 6, box)
            self.generateBox(region, box, 5, 1, 5, 7, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 5, 3, 5, 7, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 7, 2, 5, 7, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 5, 2, 7, 6, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 2, 6, box)
            if self.roomDefinition.hasOpening[3]:
              self.generateBox(region, box, 3, 3, 0, 4, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            else:
              self.generateBox(region, box, 3, 3, 0, 4, 3, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
              self.generateBox(region, box, 3, 2, 0, 4, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
              self.generateBox(region, box, 3, 1, 0, 4, 1, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            if self.roomDefinition.hasOpening[2]:
              self.generateBox(region, box, 3, 3, 7, 4, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            else:
              self.generateBox(region, box, 3, 3, 6, 4, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
              self.generateBox(region, box, 3, 2, 7, 4, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
              self.generateBox(region, box, 3, 1, 6, 4, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            if self.roomDefinition.hasOpening[4]:
              self.generateBox(region, box, 0, 3, 3, 0, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            else:
              self.generateBox(region, box, 0, 3, 3, 1, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
              self.generateBox(region, box, 0, 2, 3, 0, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
              self.generateBox(region, box, 0, 1, 3, 1, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            if self.roomDefinition.hasOpening[5]:
              self.generateBox(region, box, 7, 3, 3, 7, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            else:
              self.generateBox(region, box, 6, 3, 3, 7, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
              self.generateBox(region, box, 7, 2, 3, 7, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
              self.generateBox(region, box, 6, 1, 3, 7, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            if not manyOpenings:
              return true
        self.generateBox(region, box, 3, 1, 3, 4, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 3, 2, 3, 4, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
        self.generateBox(region, box, 3, 3, 3, 4, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        return true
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
        for k in 1'i32 .. 2'i32:
          let r1 = self.getWorldY(k)
          let r2 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r1 >= int32(r2.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 3, k, 0, box)
          let r3 = self.getWorldY(k)
          let r4 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r3 >= int32(r4.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 4, k, 0, box)
      if self.roomDefinition.hasOpening[2]:
        for m in 1'i32 .. 2'i32:
          let r5 = self.getWorldY(m)
          let r6 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 3, m, 7, box)
          let r7 = self.getWorldY(m)
          let r8 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r7 >= int32(r8.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 4, m, 7, box)
      if self.roomDefinition.hasOpening[4]:
        for n in 1'i32 .. 2'i32:
          let r9 = self.getWorldY(n)
          let r10 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r9 >= int32(r10.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 0, n, 3, box)
          let r11 = self.getWorldY(n)
          let r12 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r11 >= int32(r12.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 0, n, 4, box)
      if self.roomDefinition.hasOpening[5]:
        for p in 1'i32 .. 2'i32:
          let r13 = self.getWorldY(p)
          let r14 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r13 >= int32(r14.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 7, p, 3, box)
          let r15 = self.getWorldY(p)
          let r16 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r15 >= int32(r16.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 7, p, 4, box)
      if manyOpenings:
        self.generateBox(region, box, 3, 1, 3, 4, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 3, 2, 3, 4, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
        self.generateBox(region, box, 3, 3, 3, 4, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      return true
    if self.mainDesign != 2:
      if self.mainDesign == 1:
        self.generateBox(region, box, 2, 1, 2, 2, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 2, 1, 5, 2, 3, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 5, 1, 5, 5, 3, 5, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 5, 1, 2, 5, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.placeBlock(region, OceanMonumentPiece.mLampBlock, 2, 2, 2, box)
        self.placeBlock(region, OceanMonumentPiece.mLampBlock, 2, 2, 5, box)
        self.placeBlock(region, OceanMonumentPiece.mLampBlock, 5, 2, 5, box)
        self.placeBlock(region, OceanMonumentPiece.mLampBlock, 5, 2, 2, box)
        self.generateBox(region, box, 0, 1, 0, 1, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 0, 1, 1, 0, 3, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 0, 1, 7, 1, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 0, 1, 6, 0, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 6, 1, 7, 7, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 7, 1, 6, 7, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 6, 1, 0, 7, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.generateBox(region, box, 7, 1, 1, 7, 3, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, 1, 2, 0, box)
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, 0, 2, 1, box)
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, 1, 2, 7, box)
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, 0, 2, 6, box)
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, 6, 2, 7, box)
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, 7, 2, 6, box)
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, 6, 2, 0, box)
        self.placeBlock(region, OceanMonumentPiece.mBaseGray, 7, 2, 1, box)
        if not self.roomDefinition.hasOpening[3]:
          self.generateBox(region, box, 1, 3, 0, 6, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 1, 2, 0, 6, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 1, 1, 0, 6, 1, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        if not self.roomDefinition.hasOpening[2]:
          self.generateBox(region, box, 1, 3, 7, 6, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 1, 2, 7, 6, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 1, 1, 7, 6, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        if not self.roomDefinition.hasOpening[4]:
          self.generateBox(region, box, 0, 3, 1, 0, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 0, 2, 1, 0, 2, 6, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 0, 1, 1, 0, 1, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
        if self.roomDefinition.hasOpening[5]:
          if 0 == 0:
            return true
        else:
          self.generateBox(region, box, 7, 3, 1, 7, 3, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 7, 2, 1, 7, 2, 6, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 7, 1, 1, 7, 1, 6, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          if 0 == 0:
            return true
      else:
        if self.mainDesign != 0:
          if 0 == 0:
            return true
        else:
          self.generateBox(region, box, 0, 1, 0, 2, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 0, 3, 0, 2, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 0, 2, 0, 0, 2, 2, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 1, 2, 0, 2, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 1, 2, 1, box)
          self.generateBox(region, box, 5, 1, 0, 7, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 5, 3, 0, 7, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 7, 2, 0, 7, 2, 2, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 5, 2, 0, 6, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 2, 1, box)
          self.generateBox(region, box, 0, 1, 5, 2, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 0, 3, 5, 2, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 0, 2, 5, 0, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 1, 2, 7, 2, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 1, 2, 6, box)
          self.generateBox(region, box, 5, 1, 5, 7, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 5, 3, 5, 7, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 7, 2, 5, 7, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 5, 2, 7, 6, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 2, 6, box)
          if self.roomDefinition.hasOpening[3]:
            self.generateBox(region, box, 3, 3, 0, 4, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          else:
            self.generateBox(region, box, 3, 3, 0, 4, 3, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 3, 2, 0, 4, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 3, 1, 0, 4, 1, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          if self.roomDefinition.hasOpening[2]:
            self.generateBox(region, box, 3, 3, 7, 4, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          else:
            self.generateBox(region, box, 3, 3, 6, 4, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 3, 2, 7, 4, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 3, 1, 6, 4, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          if self.roomDefinition.hasOpening[4]:
            self.generateBox(region, box, 0, 3, 3, 0, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          else:
            self.generateBox(region, box, 0, 3, 3, 1, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 0, 2, 3, 0, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 0, 1, 3, 1, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          if self.roomDefinition.hasOpening[5]:
            self.generateBox(region, box, 7, 3, 3, 7, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          else:
            self.generateBox(region, box, 6, 3, 3, 7, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 7, 2, 3, 7, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            self.generateBox(region, box, 6, 1, 3, 7, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          if 0 == 0:
            return true
      self.generateBox(region, box, 3, 1, 3, 4, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      self.generateBox(region, box, 3, 2, 3, 4, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
      self.generateBox(region, box, 3, 3, 3, 4, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      return true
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
      for q in 1'i32 .. 2'i32:
        let r17 = self.getWorldY(q)
        let r18 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r17 >= int32(r18.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 3, q, 0, box)
        let r19 = self.getWorldY(q)
        let r20 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r19 >= int32(r20.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 4, q, 0, box)
    if self.roomDefinition.hasOpening[2]:
      for v7 in 1'i32 .. 2'i32:
        let r21 = self.getWorldY(v7)
        let r22 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r21 >= int32(r22.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 3, v7, 7, box)
        let r23 = self.getWorldY(v7)
        let r24 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r23 >= int32(r24.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 4, v7, 7, box)
    if self.roomDefinition.hasOpening[4]:
      for v8 in 1'i32 .. 2'i32:
        let r25 = self.getWorldY(v8)
        let r26 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r25 >= int32(r26.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 0, v8, 3, box)
        let r27 = self.getWorldY(v8)
        let r28 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r27 >= int32(r28.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 0, v8, 4, box)
    if self.roomDefinition.hasOpening[5]:
      for v9 in 1'i32 .. 2'i32:
        let r29 = self.getWorldY(v9)
        let r30 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r29 >= int32(r30.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 7, v9, 3, box)
        let r31 = self.getWorldY(v9)
        let r32 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r31 >= int32(r32.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 7, v9, 4, box)
    if false:
      self.generateBox(region, box, 3, 1, 3, 4, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
      self.generateBox(region, box, 3, 2, 3, 4, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
      self.generateBox(region, box, 3, 3, 3, 4, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    return true
  self.generateBox(region, box, 0, 1, 0, 2, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 3, 0, 2, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 2, 0, 0, 2, 2, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 1, 2, 0, 2, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 1, 2, 1, box)
  self.generateBox(region, box, 5, 1, 0, 7, 1, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 3, 0, 7, 3, 2, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 7, 2, 0, 7, 2, 2, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 5, 2, 0, 6, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 2, 1, box)
  self.generateBox(region, box, 0, 1, 5, 2, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 3, 5, 2, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 0, 2, 5, 0, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 1, 2, 7, 2, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 1, 2, 6, box)
  self.generateBox(region, box, 5, 1, 5, 7, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 5, 3, 5, 7, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  self.generateBox(region, box, 7, 2, 5, 7, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.generateBox(region, box, 5, 2, 7, 6, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  self.placeBlock(region, OceanMonumentPiece.mLampBlock, 6, 2, 6, box)
  if self.roomDefinition.hasOpening[3]:
    self.generateBox(region, box, 3, 3, 0, 4, 3, 0, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  else:
    self.generateBox(region, box, 3, 3, 0, 4, 3, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 3, 2, 0, 4, 2, 0, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, 3, 1, 0, 4, 1, 1, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  if self.roomDefinition.hasOpening[2]:
    self.generateBox(region, box, 3, 3, 7, 4, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  else:
    self.generateBox(region, box, 3, 3, 6, 4, 3, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 3, 2, 7, 4, 2, 7, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, 3, 1, 6, 4, 1, 7, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  if self.roomDefinition.hasOpening[4]:
    self.generateBox(region, box, 0, 3, 3, 0, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  else:
    self.generateBox(region, box, 0, 3, 3, 1, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 0, 2, 3, 0, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, 0, 1, 3, 1, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  if self.roomDefinition.hasOpening[5]:
    self.generateBox(region, box, 7, 3, 3, 7, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  else:
    self.generateBox(region, box, 6, 3, 3, 7, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 7, 2, 3, 7, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, 6, 1, 3, 7, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  if 0 != 0:
    self.generateBox(region, box, 3, 1, 3, 4, 1, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, 3, 2, 3, 4, 2, 4, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, 3, 3, 3, 4, 3, 4, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
  return true

proc destruct(self: OceanMonumentSimpleRoom) {.impl: "oceanmonumentsimpleroom_destruct".} =
  discard

proc getType(self: OceanMonumentSimpleRoom): StructurePieceType {.impl: "oceanmonumentsimpleroom_getType".} =
  sptOceanMonumentSimpleRoom
