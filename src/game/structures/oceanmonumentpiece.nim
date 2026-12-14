import api, structurestypes
proc construct(self: OceanMonumentPiece) {.impl: "oceanmonumentpiece_construct".} =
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

proc construct(self: OceanMonumentPiece, genDepth: int32) {.impl: "oceanmonumentpiece_constructV2".} =
  self.boundingBox = BoundingBox()
  self.orientation = 255
  self.genDepth = genDepth
  self.unk24 = true
  self.roomDefinition = nil
  OceanMonumentPiece.mBaseGray = makeFullBlock(bid(mPrismarine), 0)
  OceanMonumentPiece.mBaseLight = makeFullBlock(bid(mPrismarine), 2)
  OceanMonumentPiece.mBaseBlack = makeFullBlock(bid(mPrismarine), 1)
  OceanMonumentPiece.mDotDeco = makeFullBlock(bid(mPrismarine), 2)
  OceanMonumentPiece.mLampBlock = makeFullBlock(bid(mSeaLantern), 0)
  OceanMonumentPiece.mFillBlock = makeFullBlock(bid(mStillWater), 0)

proc construct(self: OceanMonumentPiece, direction: var int32, box: var BoundingBox) {.impl: "oceanmonumentpiece_constructV3".} =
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

proc construct(self: OceanMonumentPiece, genDepth: int32, direction: var int32, def: RoomDefinition, width: int32, height: int32, depth: int32) {.impl: "oceanmonumentpiece_constructV4".} =
  self.boundingBox = BoundingBox()
  self.genDepth = genDepth
  self.unk24 = true
  self.roomDefinition = nil
  self.orientation = direction
  self.roomDefinition = def
  self.boundingBox.x0 = 0
  self.boundingBox.y0 = 0
  self.boundingBox.z0 = 0
  self.boundingBox.x1 = (((if (direction and -2) == 2: width else: depth) * 8) - 1)
  self.boundingBox.y1 = ((height * 4) - 1)
  self.boundingBox.z1 = (((if (direction and -2) == 2: depth else: width) * 8) - 1)
  if direction != 4:
    if direction == 3:
      self.boundingBox.x0 = ((def.index mod 5) * 8)
      self.boundingBox.y0 = ((def.index div 25) * 4)
      self.boundingBox.z0 = (((def.index div 5) mod 5) * 8)
      self.boundingBox.x1 = ((((if (direction and -2) == 2: width else: depth) * 8) - 1) + ((def.index mod 5) * 8))
    else:
      if direction != 2:
        self.boundingBox.x0 = (((def.index div 5) mod 5) * 8)
        self.boundingBox.y0 = ((def.index div 25) * 4)
        self.boundingBox.z0 = ((def.index mod 5) * 8)
        self.boundingBox.x1 = ((((if (direction and -2) == 2: width else: depth) * 8) - 1) + (((def.index div 5) mod 5) * 8))
      else:
        self.boundingBox.x0 = ((def.index mod 5) * 8)
        self.boundingBox.y0 = ((def.index div 25) * 4)
        self.boundingBox.z0 = ((-(((def.index div 5) mod 5) + depth) * 8) + 1)
        self.boundingBox.x1 = ((((if (direction and -2) == 2: width else: depth) * 8) - 1) + ((def.index mod 5) * 8))
    self.boundingBox.y1 = (((height * 4) - 1) + ((def.index div 25) * 4))
    self.boundingBox.z1 = (if direction == 3: ((((if (direction and -2) == 2: depth else: width) * 8) - 1) + (((def.index div 5) mod 5) * 8)) else: (if direction != 2: ((((if (direction and -2) == 2: depth else: width) * 8) - 1) + ((def.index mod 5) * 8)) else: (((if (direction and -2) == 2: depth else: width) * 8) + (-(((def.index div 5) mod 5) + depth) * 8))))
    OceanMonumentPiece.mBaseGray = makeFullBlock(bid(mPrismarine), 0)
    OceanMonumentPiece.mBaseLight = makeFullBlock(bid(mPrismarine), 2)
    OceanMonumentPiece.mBaseBlack = makeFullBlock(bid(mPrismarine), 1)
    OceanMonumentPiece.mDotDeco = makeFullBlock(bid(mPrismarine), 2)
    OceanMonumentPiece.mLampBlock = makeFullBlock(bid(mSeaLantern), 0)
    OceanMonumentPiece.mFillBlock = makeFullBlock(bid(mStillWater), 0)
    return
  self.boundingBox.x0 = ((-(((def.index div 5) mod 5) + depth) * 8) + 1)
  self.boundingBox.y0 = ((def.index div 25) * 4)
  self.boundingBox.z0 = ((def.index mod 5) * 8)
  self.boundingBox.x1 = (((if (direction and -2) == 2: width else: depth) * 8) + (-(((def.index div 5) mod 5) + depth) * 8))
  self.boundingBox.y1 = (((height * 4) - 1) + ((def.index div 25) * 4))
  self.boundingBox.z1 = ((((if (direction and -2) == 2: depth else: width) * 8) - 1) + ((def.index mod 5) * 8))
  OceanMonumentPiece.mBaseGray = makeFullBlock(bid(mPrismarine), 0)
  OceanMonumentPiece.mBaseLight = makeFullBlock(bid(mPrismarine), 2)
  OceanMonumentPiece.mBaseBlack = makeFullBlock(bid(mPrismarine), 1)
  OceanMonumentPiece.mDotDeco = makeFullBlock(bid(mPrismarine), 2)
  OceanMonumentPiece.mLampBlock = makeFullBlock(bid(mSeaLantern), 0)
  OceanMonumentPiece.mFillBlock = makeFullBlock(bid(mStillWater), 0)

proc addAdditionalSaveData(self: OceanMonumentPiece, tag: CompoundTag) {.impl: "oceanmonumentpiece_addAdditionalSaveData".} =
  discard

proc readAdditionalSaveData(self: OceanMonumentPiece, tag: CompoundTag) {.impl: "oceanmonumentpiece_readAdditionalSaveData".} =
  discard

proc getWorldX(self: OceanMonumentPiece, x: int32, z: int32): int32 {.impl: "oceanmonumentpiece_getWorldX".} =
  case self.orientation
  of 2, 3: x + self.boundingBox.x0
  of 4: self.boundingBox.x1 - z
  of 5: z + self.boundingBox.x0
  else: x

proc getWorldZ(self: OceanMonumentPiece, x: int32, z: int32): int32 {.impl: "oceanmonumentpiece_getWorldZ".} =
  case self.orientation
  of 4, 5: x + self.boundingBox.z0
  of 3: z + self.boundingBox.z0
  of 2: self.boundingBox.z1 - z
  else: z

proc generateWaterBox(self: OceanMonumentPiece, region: BlockSource, box: BoundingBox, a2: int32, a3: int32, a4: int32, a5: int32, a6: int32, a7: int32, flag: bool) {.impl: "oceanmonumentpiece_generateWaterBox".} =
  if a3 <= a6:
    var i: int32 = a3
    while true:
      if a2 <= a5:
        var j: int32 = a2
        while true:
          if a4 <= a7:
            if not flag:
              var k: int32 = a4
              while true:
                let r1 = self.getWorldY(i)
                let r2 = region.getDimension2()
                self.placeBlock(region, (if r1 >= int32(r2.seaLevel): makeFullBlock(bid(mAir), 0) else: makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0)), j, i, k, box)
                if k >= a7:
                  break
                inc k
            else:
              var m: int32 = a4
              while true:
                if self.getBlock(region, j, i, m, box) != BlockID.AIR:
                  let r3 = self.getWorldY(i)
                  let r4 = region.getDimension2()
                  self.placeBlock(region, (if r3 >= int32(r4.seaLevel): makeFullBlock(bid(mAir), 0) else: makeFullBlock(OceanMonumentPiece.mFillBlock.id, 0)), j, i, m, box)
                if m >= a7:
                  break
                inc m
          if j >= a5:
            break
          inc j
      if i >= a6:
        break
      inc i

proc generateDefaultFloor(self: OceanMonumentPiece, region: BlockSource, box: BoundingBox, a2: int32, a3: int32, flag: bool) {.impl: "oceanmonumentpiece_generateDefaultFloor".} =
  if not flag:
    self.generateBox(region, box, a2, 0, a3, (a2 + 7), 0, (a3 + 7), OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  else:
    self.generateBox(region, box, a2, 0, a3, (a2 + 2), 0, (a3 + 7), OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, (a2 + 5), 0, a3, (a2 + 7), 0, (a3 + 7), OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, (a2 + 3), 0, a3, (a2 + 4), 0, (a3 + 2), OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, (a2 + 3), 0, (a3 + 5), (a2 + 4), 0, (a3 + 7), OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
    self.generateBox(region, box, (a2 + 3), 0, (a3 + 2), (a2 + 4), 0, (a3 + 2), OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, (a2 + 3), 0, (a3 + 5), (a2 + 4), 0, (a3 + 5), OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, (a2 + 2), 0, (a3 + 3), (a2 + 2), 0, (a3 + 4), OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
    self.generateBox(region, box, (a2 + 5), 0, (a3 + 3), (a2 + 5), 0, (a3 + 4), OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)

proc generateBoxOnFillOnly(self: OceanMonumentPiece, region: BlockSource, box: BoundingBox, a2: int32, a3: int32, a4: int32, a5: int32, a6: int32, a7: int32, blk: FullBlock) {.impl: "oceanmonumentpiece_generateBoxOnFillOnly".} =
  if a3 <= a6:
    if a2 <= a5:
      var i: int32 = a3
      while true:
        if a4 <= a7:
          var j: int32 = a2
          while true:
            var k: int32 = a4
            while true:
              if self.getBlock(region, j, i, k, box) == OceanMonumentPiece.mFillBlock.id:
                self.placeBlock(region, blk, j, i, k, box)
              if k >= a7:
                break
              inc k
            if j >= a5:
              break
            inc j
        if i >= a6:
          break
        inc i

proc spawnElder(self: OceanMonumentPiece, region: BlockSource, box: BoundingBox, a2: int32, a3: int32, a4: int32) {.impl: "oceanmonumentpiece_spawnElder".} =
  let x = self.getWorldX(a2, a4)
  let y = self.getWorldY(a3)
  let z = self.getWorldZ(a2, a4)
  let spawner = region.getLevel2().getSpawner()
  let identifier = initEntityDefinitionIdentifier(GlobalScope.entityTypeToString(EntityType(0xb32), EntityTypeNamespaceRules(1)))
  let pos = Vec3(x: float32(x) + 0.5'f32, y: float32(y), z: float32(z) + 0.5'f32)
  let mob = spawner[].spawnMob(region, identifier, nil, pos, false, true, false)
  if mob != nil:
    cast[Guardian](mob).setElder(true)
    mob.heal(mob.getMaxHealth())

proc chunkIntersects(self: OceanMonumentPiece, box: BoundingBox, x0: int32, z0: int32, x1: int32, z1: int32): bool {.impl: "oceanmonumentpiece_chunkIntersects".} =
  let r1 = self.getWorldX(x0, z0)
  let r2 = self.getWorldZ(x0, z0)
  let r3 = self.getWorldX(x1, z1)
  let r4 = self.getWorldZ(x1, z1)
  if box.x1 >= (if r1 <= r3: r1 else: r3):
    if box.x0 <= (if r1 >= r3: r1 else: r3):
      if box.z1 >= (if r2 <= r4: r2 else: r4):
        return box.z0 <= (if r2 >= r4: r2 else: r4)
      else:
        return false
    else:
      return false
  else:
    return false

proc postProcessMobsAt(self: OceanMonumentPiece, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "oceanmonumentpiece_postProcessMobsAt".} =
  discard

proc destruct(self: OceanMonumentPiece) {.impl: "oceanmonumentpiece_destruct".} =
  discard
