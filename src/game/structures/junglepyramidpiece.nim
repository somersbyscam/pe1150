import api, structurestypes

proc stShift(s: BlockState): uint32 {.inline.} =
  (s.endBit + 1 - s.numBits) and 0x1f

proc construct(self: JunglePyramidPiece, x: int32, z: int32) {.impl: "junglepyramidpiece_construct".} =
  self.heightPosition = -1
  self.depth = 15
  self.orientation = 0
  self.genDepth = 0
  self.width = 12
  self.height = 10
  self.boundingBox = BoundingBox(x0: x, y0: 64, z0: z, x1: x + 11, y1: 73, z1: z + 14)
  self.placedFlags = [false, false, false, false]

proc addAdditionalSaveData(self: JunglePyramidPiece, tag: CompoundTag) {.impl: "junglepyramidpiece_addAdditionalSaveData".} =
  ScatteredFeaturePiece_addAdditionalSaveData(self, tag)
  tag.putBoolean("hasPlacedMainChest", self.placedFlags[0])
  tag.putBoolean("hasPlacedHiddenChest", self.placedFlags[1])
  tag.putBoolean("hasPlacedTrap0", self.placedFlags[2])
  tag.putBoolean("hasPlacedTrap1", self.placedFlags[3])

proc readAdditionalSaveData(self: JunglePyramidPiece, tag: CompoundTag) {.impl: "junglepyramidpiece_readAdditionalSaveData".} =
  ScatteredFeaturePiece_readAdditionalSaveData(self, tag)
  self.placedFlags[0] = tag.getBoolean("hasPlacedMainChest")
  self.placedFlags[1] = tag.getBoolean("hasPlacedHiddenChest")
  self.placedFlags[2] = tag.getBoolean("hasPlacedTrap0")
  self.placedFlags[3] = tag.getBoolean("hasPlacedTrap1")

proc postProcess(self: JunglePyramidPiece, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "junglepyramidpiece_postProcess".} =
  var JVar21, cVar15: bool
  var bVar20, bVar25, uVar16, uVar17, uVar18, uVar19: uint8
  var iVar26, iVar27: int32
  var uVar23: uint32
  cVar15 = self.updateAverageGroundHeight(region, box, 0)
  if cVar15:
    uVar16 = uint8(self.getOrientationData(asBlock(Block.mStoneStairs), 3))
    uVar17 = uint8(self.getOrientationData(asBlock(Block.mStoneStairs), 2))
    uVar18 = uint8(self.getOrientationData(asBlock(Block.mStoneStairs), 0))
    uVar19 = uint8(self.getOrientationData(asBlock(Block.mStoneStairs), 1))
    self.generateBox(region, box, 0, -4, 0, self.width - 1, 0, self.depth - 1, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 2, 1, 2, 9, 2, 2, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 2, 1, 12, 9, 2, 12, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 2, 1, 3, 2, 2, 11, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 9, 1, 3, 9, 2, 11, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, 3, 1, 10, 6, 1, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, 3, 13, 10, 6, 13, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, 3, 2, 1, 6, 12, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 10, 3, 2, 10, 6, 12, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 2, 3, 2, 9, 3, 12, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 2, 6, 2, 9, 6, 12, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 3, 7, 3, 8, 7, 11, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 4, 8, 4, 7, 8, 10, false, random, JunglePyramidPiece.stoneSelector)
    self.generateAirBox(region, box, 3, 1, 3, 8, 2, 11)
    self.generateAirBox(region, box, 4, 3, 6, 7, 3, 9)
    self.generateAirBox(region, box, 2, 4, 2, 9, 5, 12)
    self.generateAirBox(region, box, 4, 6, 5, 7, 6, 9)
    self.generateAirBox(region, box, 5, 7, 6, 6, 7, 8)
    self.generateAirBox(region, box, 5, 1, 2, 6, 2, 2)
    self.generateAirBox(region, box, 5, 2, 12, 6, 2, 12)
    self.generateAirBox(region, box, 5, 5, 1, 6, 5, 1)
    self.generateAirBox(region, box, 5, 5, 13, 6, 5, 13)
    self.placeBlock(region, makeFullBlock(bid(mAir), 0), 1, 5, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mAir), 0), 10, 5, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mAir), 0), 1, 5, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mAir), 0), 10, 5, 9, box)
    self.generateBox(region, box, 2, 4, 0, 2, 5, 0, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 4, 4, 0, 4, 5, 0, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 7, 4, 0, 7, 5, 0, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 9, 4, 0, 9, 5, 0, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 2, 4, 14, 2, 5, 14, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 4, 4, 14, 4, 5, 14, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 7, 4, 14, 7, 5, 14, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 9, 4, 14, 9, 5, 14, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 5, 6, 0, 6, 6, 0, false, random, JunglePyramidPiece.stoneSelector)
    iVar26 = 0
    while true:
      self.generateBox(region, box, iVar26, 4, 2, iVar26, 5, 2, false, random, JunglePyramidPiece.stoneSelector)
      self.generateBox(region, box, iVar26, 4, 4, iVar26, 5, 4, false, random, JunglePyramidPiece.stoneSelector)
      self.generateBox(region, box, iVar26, 4, 6, iVar26, 5, 6, false, random, JunglePyramidPiece.stoneSelector)
      self.generateBox(region, box, iVar26, 4, 8, iVar26, 5, 8, false, random, JunglePyramidPiece.stoneSelector)
      self.generateBox(region, box, iVar26, 4, 10, iVar26, 5, 10, false, random, JunglePyramidPiece.stoneSelector)
      self.generateBox(region, box, iVar26, 4, 12, iVar26, 5, 12, false, random, JunglePyramidPiece.stoneSelector)
      self.generateBox(region, box, iVar26, 6, 5, iVar26, 6, 5, false, random, JunglePyramidPiece.stoneSelector)
      self.generateBox(region, box, iVar26, 6, 9, iVar26, 6, 9, false, random, JunglePyramidPiece.stoneSelector)
      iVar26 = iVar26 + 11
      if not (iVar26 < 12): break
    self.generateBox(region, box, 2, 7, 2, 2, 9, 2, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 9, 7, 2, 9, 9, 2, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 2, 7, 12, 2, 9, 12, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 9, 7, 12, 9, 9, 12, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 4, 9, 4, 4, 9, 4, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 7, 9, 4, 7, 9, 4, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 4, 9, 10, 4, 9, 10, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 7, 9, 10, 7, 9, 10, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 5, 9, 7, 6, 9, 7, false, random, JunglePyramidPiece.stoneSelector)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 5, 9, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 6, 9, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar17), 5, 9, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar17), 6, 9, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 4, 0, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 5, 0, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 6, 0, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 7, 0, 0, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 4, 1, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 4, 2, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 4, 3, 10, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 7, 1, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 7, 2, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar16), 7, 3, 10, box)
    self.generateBox(region, box, 4, 1, 9, 4, 1, 9, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 7, 1, 9, 7, 1, 9, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 4, 1, 10, 7, 2, 10, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 5, 4, 5, 6, 4, 5, false, random, JunglePyramidPiece.stoneSelector)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar18), 4, 4, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar19), 7, 4, 5, box)
    iVar27 = 0
    iVar26 = 6
    while true:
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar17), 5, iVar27, iVar26, box)
      self.placeBlock(region, makeFullBlock(bid(mStoneStairs), uVar17), 6, iVar27, iVar26, box)
      self.generateAirBox(region, box, 5, iVar27, iVar26 + 1, 6, iVar27, iVar26 + 3)
      iVar27 = iVar27 - 1
      iVar26 = iVar26 + 1
      if not (iVar27 != -4): break
    self.generateAirBox(region, box, 1, -3, 12, 10, -1, 13)
    self.generateAirBox(region, box, 1, -3, 1, 3, -1, 13)
    self.generateAirBox(region, box, 1, -3, 1, 9, -1, 5)
    self.generateBox(region, box, 1, -3, 1, 1, -2, 1, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -3, 3, 1, -2, 3, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -3, 5, 1, -2, 5, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -3, 7, 1, -2, 7, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -3, 9, 1, -2, 9, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -3, 11, 1, -2, 11, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -3, 13, 1, -2, 13, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -1, 2, 3, -1, 2, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -1, 4, 3, -1, 4, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -1, 6, 3, -1, 6, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -1, 8, 3, -1, 8, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -1, 10, 3, -1, 10, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 1, -1, 12, 3, -1, 12, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 2, -2, 1, 5, -2, 1, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 7, -2, 1, 9, -2, 1, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 6, -3, 1, 6, -3, 1, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 6, -1, 1, 6, -1, 1, false, random, JunglePyramidPiece.stoneSelector)
    var st = asBlock(Block.mTripwireHook).getBlockState(BlockStateBlockStates(2))
    let attachedShift = stShift(st)
    discard st.getMask()
    st = asBlock(Block.mTripwireHook).getBlockState(BlockStateBlockStates(12))
    uVar23 = self.getOrientationData(asBlock(Block.mTripwireHook), 3)
    bVar20 = uint8(st.getMask())
    bVar25 = ((bVar20 xor 255) and uint8(1'u32 shl attachedShift)) or uint8((uVar23 and 255) shl stShift(st))
    self.placeBlock(region, makeFullBlock(bid(mTripwireHook), bVar25), 1, -3, 8, box)
    st = asBlock(Block.mTripwireHook).getBlockState(BlockStateBlockStates(12))
    uVar23 = self.getOrientationData(asBlock(Block.mTripwireHook), 1)
    bVar20 = uint8(st.getMask())
    self.placeBlock(region, makeFullBlock(bid(mTripwireHook), ((not bVar20) and bVar25) or uint8((uVar23 and 255) shl stShift(st))), 4, -3, 8, box)
    st = asBlock(Block.mTripwire).getBlockState(BlockStateBlockStates(2))
    discard st.getMask()
    bVar20 = uint8(1'u32 shl stShift(st))
    self.placeBlock(region, makeFullBlock(bid(mTripwire), bVar20), 2, -3, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mTripwire), bVar20), 3, -3, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 5, -3, 7, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 5, -3, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 5, -3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 5, -3, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 5, -3, 3, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 5, -3, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 5, -3, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 4, -3, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 3, -3, 1, box)
    if not self.placedFlags[2]:
      JVar21 = self.createDispenser(region, box, random, 3, -2, 1, 3, "loot_tables/chests/dispenser_trap.json")
      self.placedFlags[2] = JVar21
    self.placeBlock(region, makeFullBlock(bid(mVine), lo8(VineBlock.VINE_ALL)), 3, -2, 2, box)
    st = asBlock(Block.mTripwireHook).getBlockState(BlockStateBlockStates(12))
    uVar23 = self.getOrientationData(asBlock(Block.mTripwireHook), 0)
    bVar25 = uint8(st.getMask())
    bVar25 = ((bVar25 xor 255) and bVar20) or uint8((uVar23 and 255) shl stShift(st))
    self.placeBlock(region, makeFullBlock(bid(mTripwireHook), bVar25), 7, -3, 1, box)
    st = asBlock(Block.mTripwireHook).getBlockState(BlockStateBlockStates(12))
    uVar23 = self.getOrientationData(asBlock(Block.mTripwireHook), 2)
    bVar20 = uint8(st.getMask())
    self.placeBlock(region, makeFullBlock(bid(mTripwireHook), ((not bVar20) and bVar25) or uint8((uVar23 and 255) shl stShift(st))), 7, -3, 5, box)
    st = asBlock(Block.mTripwire).getBlockState(BlockStateBlockStates(2))
    discard st.getMask()
    uVar16 = uint8(1'u32 shl stShift(st))
    self.placeBlock(region, makeFullBlock(bid(mTripwire), uVar16), 7, -3, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mTripwire), uVar16), 7, -3, 3, box)
    self.placeBlock(region, makeFullBlock(bid(mTripwire), uVar16), 7, -3, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 8, -3, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 9, -3, 6, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 9, -3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 9, -3, 4, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 9, -2, 4, box)
    if not self.placedFlags[3]:
      JVar21 = self.createDispenser(region, box, random, 9, -2, 3, 4, "loot_tables/chests/dispenser_trap.json")
      self.placedFlags[3] = JVar21
    self.placeBlock(region, makeFullBlock(bid(mVine), lo8(VineBlock.VINE_ALL)), 8, -1, 3, box)
    self.placeBlock(region, makeFullBlock(bid(mVine), lo8(VineBlock.VINE_ALL)), 8, -2, 3, box)
    if not self.placedFlags[0]:
      JVar21 = self.createChest(region, box, random, 8, -3, 3, 1, "loot_tables/chests/jungle_temple.json")
      self.placedFlags[0] = JVar21
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 9, -3, 2, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 8, -3, 1, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 4, -3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 5, -2, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 5, -1, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 6, -3, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 7, -2, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 7, -1, 5, box)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 8, -3, 5, box)
    self.generateBox(region, box, 9, -1, 1, 9, -1, 5, false, random, JunglePyramidPiece.stoneSelector)
    self.generateAirBox(region, box, 8, -3, 8, 10, -1, 10)
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 3), 8, -2, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 3), 9, -2, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mStoneBrick), 3), 10, -2, 11, box)
    self.placeBlock(region, makeFullBlock(bid(mLever), uint8(self.getOrientationData(asBlock(Block.mLever), 3))), 8, -2, 12, box)
    self.placeBlock(region, makeFullBlock(bid(mLever), uint8(self.getOrientationData(asBlock(Block.mLever), 3))), 9, -2, 12, box)
    self.placeBlock(region, makeFullBlock(bid(mLever), uint8(self.getOrientationData(asBlock(Block.mLever), 3))), 10, -2, 12, box)
    self.generateBox(region, box, 8, -3, 8, 8, -3, 10, false, random, JunglePyramidPiece.stoneSelector)
    self.generateBox(region, box, 10, -3, 8, 10, -3, 10, false, random, JunglePyramidPiece.stoneSelector)
    self.placeBlock(region, makeFullBlock(bid(mMossyCobblestone), 0), 10, -2, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 8, -2, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 8, -2, 10, box)
    self.placeBlock(region, makeFullBlock(bid(mRedStoneDust), 0), 10, -1, 9, box)
    self.placeBlock(region, makeFullBlock(bid(mStickyPiston), 1), 9, -2, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mStickyPiston), uint8(self.getOrientationData(asBlock(Block.mStickyPiston), 5))), 10, -2, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mStickyPiston), uint8(self.getOrientationData(asBlock(Block.mStickyPiston), 5))), 10, -1, 8, box)
    self.placeBlock(region, makeFullBlock(bid(mUnpoweredRepeater), uint8(self.getOrientationData(asBlock(Block.mUnpoweredRepeater), 0))), 10, -2, 10, box)
    if not self.placedFlags[1]:
      JVar21 = self.createChest(region, box, random, 9, -3, 10, 0, "loot_tables/chests/jungle_temple.json")
      self.placedFlags[1] = JVar21
  return cVar15

proc destruct(self: JunglePyramidPiece) {.impl: "junglepyramidpiece_destruct".} =
  discard

proc getType(self: JunglePyramidPiece): StructurePieceType {.impl: "junglepyramidpiece_getType".} =
  sptJunglePyramidPiece
