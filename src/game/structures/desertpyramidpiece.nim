import api, structurestypes

proc construct(self: DesertPyramidPiece, x: int32, z: int32) {.impl: "desertpyramidpiece_construct".} =
  self.heightPosition = -1
  self.depth = 21
  self.orientation = 0
  self.genDepth = 0
  self.width = 21
  self.height = 15
  self.boundingBox = BoundingBox(x0: x, y0: 64, z0: z, x1: x + 20, y1: 78, z1: z + 20)
  self.hasPlacedChest = [false, false, false, false]

proc addAdditionalSaveData(self: DesertPyramidPiece, tag: CompoundTag) {.impl: "desertpyramidpiece_addAdditionalSaveData".} =
  ScatteredFeaturePiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("hasPlacedChest0", self.hasPlacedChest[0])
  tag.putBoolean("hasPlacedChest1", self.hasPlacedChest[1])
  tag.putBoolean("hasPlacedChest2", self.hasPlacedChest[2])
  tag.putBoolean("hasPlacedChest3", self.hasPlacedChest[3])

proc readAdditionalSaveData(self: DesertPyramidPiece, tag: CompoundTag) {.impl: "desertpyramidpiece_readAdditionalSaveData".} =
  ScatteredFeaturePiece_readAdditionalSaveData(self, tag)
  self.hasPlacedChest[0] = tag.getBoolean("hasPlacedChest0")
  self.hasPlacedChest[1] = tag.getBoolean("hasPlacedChest1")
  self.hasPlacedChest[2] = tag.getBoolean("hasPlacedChest2")
  self.hasPlacedChest[3] = tag.getBoolean("hasPlacedChest3")

proc postProcess(self: DesertPyramidPiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "desertpyramidpiece_postProcess".} =
  var iVar14, iVar17, iVar18, loc340: int32
  var uVar10, uVar11, uVar12, uVar7, uVar8, uVar9: uint8
  self.generateBox(region, box, 0, -4, 0, self.width - 1, 0, self.depth - 1, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  iVar14 = -3
  iVar18 = 1
  while true:
    self.generateBox(region, box, iVar18, iVar18, iVar18, iVar14 + 1 + self.width, iVar18, iVar14 + 1 + self.depth, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
    iVar17 = iVar18 + 1
    self.generateBox(region, box, iVar17, iVar18, iVar17, self.width + iVar14, iVar18, self.depth + iVar14, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
    iVar14 = iVar14 - 1
    iVar18 = iVar17
    if not (iVar17 != 10): break
  loc340 = self.width
  if 0 < loc340:
    iVar18 = self.depth
    iVar14 = 0
    while true:
      if 0 < iVar18:
        iVar17 = 0
        while true:
          self.fillColumnDown(region, makeFullBlock(bid(mSandStone), 0), iVar14, -5, iVar17, box)
          iVar17 = iVar17 + 1
          iVar18 = self.depth
          if not (iVar17 < iVar18): break
        loc340 = self.width
      iVar14 = iVar14 + 1
      if not (iVar14 < loc340): break
  uVar7 = uint8(self.getOrientationData(asBlock(Block.mSandstoneStairs), 3))
  uVar8 = uint8(self.getOrientationData(asBlock(Block.mSandstoneStairs), 2))
  uVar9 = uint8(self.getOrientationData(asBlock(Block.mSandstoneStairs), 0))
  uVar10 = uint8(self.getOrientationData(asBlock(Block.mSandstoneStairs), 1))
  uVar11 = uint8(ColoredBlock.getBlockDataForItemAuxValue(14))
  uVar12 = uint8(ColoredBlock.getBlockDataForItemAuxValue(4))
  self.generateBox(region, box, 0, 0, 0, 4, 9, 4, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, 1, 10, 1, 3, 10, 3, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar7), 2, 10, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar8), 2, 10, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar9), 0, 10, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar10), 4, 10, 2, box)
  self.generateBox(region, box, self.width - 5, 0, 0, self.width - 1, 9, 4, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, self.width - 4, 10, 1, self.width - 2, 10, 3, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar7), self.width - 3, 10, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar8), self.width - 3, 10, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar9), self.width - 5, 10, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar10), self.width - 1, 10, 2, box)
  self.generateBox(region, box, 8, 0, 0, 12, 4, 4, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, 9, 1, 0, 11, 3, 4, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 9, 1, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 9, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 9, 3, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 10, 3, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 11, 3, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 11, 2, 1, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 11, 1, 1, box)
  self.generateBox(region, box, 4, 1, 1, 8, 3, 3, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, 4, 1, 2, 8, 2, 2, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, 12, 1, 1, 16, 3, 3, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, 12, 1, 2, 16, 2, 2, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, 5, 4, 5, self.width - 6, 4, self.depth - 6, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, 9, 4, 9, 11, 4, 11, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, 8, 1, 8, 8, 3, 8, bid(mSandStone), 2, bid(mSandStone), 0, false)
  self.generateBox(region, box, 12, 1, 8, 12, 3, 8, bid(mSandStone), 2, bid(mSandStone), 0, false)
  self.generateBox(region, box, 8, 1, 12, 8, 3, 12, bid(mSandStone), 2, bid(mSandStone), 0, false)
  self.generateBox(region, box, 12, 1, 12, 12, 3, 12, bid(mSandStone), 2, bid(mSandStone), 0, false)
  self.generateBox(region, box, 1, 1, 5, 4, 4, 11, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, self.width - 5, 1, 5, self.width - 2, 4, 11, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, 6, 7, 9, 6, 7, 11, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, self.width - 7, 7, 9, self.width - 7, 7, 11, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, 5, 5, 9, 5, 7, 11, bid(mSandStone), 2, bid(mSandStone), 2, false)
  self.generateBox(region, box, self.width - 6, 5, 9, self.width - 6, 7, 11, bid(mSandStone), 2, bid(mSandStone), 2, false)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 5, 5, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 5, 6, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 6, 6, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), self.width - 6, 5, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), self.width - 6, 6, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), self.width - 7, 6, 10, box)
  self.generateBox(region, box, 2, 4, 4, 2, 6, 4, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, self.width - 3, 4, 4, self.width - 3, 6, 4, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar7), 2, 4, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar7), 2, 3, 4, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar7), self.width - 3, 4, 5, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar7), self.width - 3, 3, 4, box)
  self.generateBox(region, box, 1, 1, 3, 2, 2, 3, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, self.width - 3, 1, 3, self.width - 2, 2, 3, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), 0), 1, 1, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), 0), self.width - 2, 1, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 1), 1, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mStoneSlab), 1), self.width - 2, 2, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar10), 2, 1, 2, box)
  self.placeBlock(region, makeFullBlock(bid(mSandstoneStairs), uVar9), self.width - 3, 1, 2, box)
  self.generateBox(region, box, 4, 3, 5, 4, 3, 18, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, self.width - 5, 3, 5, self.width - 5, 3, 17, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, 3, 1, 5, 4, 2, 16, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  self.generateBox(region, box, self.width - 6, 1, 5, self.width - 5, 2, 16, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  iVar18 = 5
  while true:
    self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 4, 1, iVar18, box)
    self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), 4, 2, iVar18, box)
    self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), self.width - 5, 1, iVar18, box)
    self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), self.width - 5, 2, iVar18, box)
    iVar18 = iVar18 + 2
    if not (iVar18 < 18): break
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 10, 0, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 10, 0, 8, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 9, 0, 9, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 11, 0, 9, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 8, 0, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 12, 0, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 7, 0, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 13, 0, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 9, 0, 11, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 11, 0, 11, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 10, 0, 12, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 10, 0, 13, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar12), 10, 0, 10, box)
  iVar18 = self.width
  if 0 < iVar18:
    iVar14 = 0
    while true:
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 2, 1, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 2, 2, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 2, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 3, 1, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 3, 2, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 3, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 4, 1, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), iVar14, 4, 2, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 4, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 5, 1, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 5, 2, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 5, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 6, 1, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), iVar14, 6, 2, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 6, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 7, 1, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 7, 2, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 7, 3, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 8, 1, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 8, 2, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 8, 3, box)
      iVar18 = self.width
      iVar14 = iVar14 - 1 + iVar18
      if not (iVar14 < iVar18): break
  if 1 < iVar18 - 3:
    iVar18 = 2
    while true:
      iVar14 = iVar18 - 1
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 2, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar18, 2, 0, box)
      iVar17 = iVar18 + 1
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar17, 2, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 3, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar18, 3, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar17, 3, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 4, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), iVar18, 4, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar17, 4, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 5, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar18, 5, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar17, 5, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 6, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), iVar18, 6, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar17, 6, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar14, 7, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar18, 7, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), iVar17, 7, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar14, 8, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar18, 8, 0, box)
      self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), iVar17, 8, 0, box)
      iVar18 = iVar18 - 5 + self.width
      if not (iVar18 <= self.width - 3): break
  self.generateBox(region, box, 8, 4, 0, 12, 6, 0, bid(mSandStone), 2, bid(mSandStone), 2, false)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 8, 6, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, 6, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 9, 5, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), 10, 5, 0, box)
  self.placeBlock(region, makeFullBlock(bid(mStainedClay), uVar11), 11, 5, 0, box)
  self.generateBox(region, box, 8, -14, 8, 12, -11, 12, bid(mSandStone), 2, bid(mSandStone), 2, false)
  self.generateBox(region, box, 8, -10, 8, 12, -10, 12, bid(mSandStone), 1, bid(mSandStone), 1, false)
  self.generateBox(region, box, 8, -9, 8, 12, -9, 12, bid(mSandStone), 2, bid(mSandStone), 2, false)
  self.generateBox(region, box, 8, -8, 8, 12, -1, 12, makeFullBlock(bid(mSandStone), 0), makeFullBlock(bid(mSandStone), 0), false)
  self.generateBox(region, box, 9, -11, 9, 11, -1, 11, makeFullBlock(bid(mAir), 0), makeFullBlock(bid(mAir), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mStonePressurePlate), 0), 10, -11, 10, box)
  self.generateBox(region, box, 9, -13, 9, 11, -13, 11, makeFullBlock(bid(mTNT), 0), makeFullBlock(bid(mAir), 0), false)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 8, -11, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 8, -10, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), 7, -10, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 7, -11, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, -11, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 12, -10, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), 13, -10, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 13, -11, 10, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 10, -11, 8, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 10, -10, 8, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), 10, -10, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 10, -11, 7, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 10, -11, 12, box)
  self.placeBlock(region, makeFullBlock(bid(mAir), 0), 10, -10, 12, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 1), 10, -10, 13, box)
  self.placeBlock(region, makeFullBlock(bid(mSandStone), 2), 10, -11, 13, box)
  for i in 0 ..< 4:
    if not self.hasPlacedChest[i]:
      self.hasPlacedChest[i] = self.createChest(region, box, random, i32at(Direction.STEP_X, i) * 2 + 10, -11, i32at(Direction.STEP_Z, i) * 2 + 10, [0'i32, 3, 2, 1][i], "loot_tables/chests/desert_pyramid.json")
  return true

proc destruct(self: DesertPyramidPiece) {.impl: "desertpyramidpiece_destruct".} =
  discard

proc getType(self: DesertPyramidPiece): StructurePieceType {.impl: "desertpyramidpiece_getType".} =
  sptDesertPyramidPiece
