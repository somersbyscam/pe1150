import api

func stateValue(st: BlockState, data: uint8): uint32 =
  (uint32(data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: FireBlock, name: string, id: int32) {.impl: "fireblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xd)))
  self.aabb = initAABB()
  self.unk20 = true
  self.setFlammable(Block.mWoodPlanks.blockId, 5, 20)
  self.setFlammable(Block.mDoubleWoodenSlab.blockId, 5, 20)
  self.setFlammable(Block.mWoodenSlab.blockId, 5, 20)
  self.setFlammable(Block.mFence.blockId, 5, 20)
  self.setFlammable(Block.mFenceGateOak.blockId, 5, 20)
  self.setFlammable(Block.mSpuceFenceGate.blockId, 5, 20)
  self.setFlammable(Block.mBirchFenceGate.blockId, 5, 20)
  self.setFlammable(Block.mJungleFenceGate.blockId, 5, 20)
  self.setFlammable(Block.mAcaciaFenceGate.blockId, 5, 20)
  self.setFlammable(Block.mDarkOakFenceGate.blockId, 5, 20)
  self.setFlammable(Block.mSign.blockId, 5, 20)
  self.setFlammable(Block.mWallSign.blockId, 5, 20)
  self.setFlammable(Block.mOakStairs.blockId, 5, 20)
  self.setFlammable(Block.mBirchStairs.blockId, 5, 20)
  self.setFlammable(Block.mSpruceStairs.blockId, 5, 20)
  self.setFlammable(Block.mJungleStairs.blockId, 5, 20)
  self.setFlammable(Block.mAcaciaStairs.blockId, 5, 20)
  self.setFlammable(Block.mDarkOakStairs.blockId, 5, 20)
  self.setFlammable(Block.mLog.blockId, 5, 5)
  self.setFlammable(Block.mLog2.blockId, 5, 5)
  self.setFlammable(Block.mLeaves.blockId, 30, 60)
  self.setFlammable(Block.mLeaves2.blockId, 30, 60)
  self.setFlammable(Block.mBookshelf.blockId, 30, 20)
  self.setFlammable(Block.mTNT.blockId, 15, 100)
  self.setFlammable(Block.mTallgrass.blockId, 60, 100)
  self.setFlammable(Block.mDeadBush.blockId, 60, 100)
  self.setFlammable(Block.mDoublePlant.blockId, 60, 100)
  self.setFlammable(Block.mYellowFlower.blockId, 60, 100)
  self.setFlammable(Block.mRedFlower.blockId, 60, 100)
  self.setFlammable(Block.mWool.blockId, 30, 60)
  self.setFlammable(Block.mWoolCarpet.blockId, 30, 20)
  self.setFlammable(Block.mVine.blockId, 15, 100)
  self.setFlammable(Block.mCoalBlock.blockId, 5, 5)
  self.setFlammable(Block.mHayBlock.blockId, 60, 20)
  self.setSolid(false)
  self.setTicking(true)
  self.renderLayer = BlockRenderLayer(6)
  self.properties = BlockProperty(0x2000000)
  self.canBuildOver = true
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc setFlammable(self: FireBlock, id: BlockID, flameOdds: int32, burnOdds: int32) {.impl: "fireblock_setFlammable".} =
  self.flameOdds[id.value] = flameOdds
  self.burnOdds[id.value] = burnOdds
proc getAABB(self: FireBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "fireblock_getAABB".} =
  self.aabb

proc getResourceCount(self: FireBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "fireblock_getResourceCount".} =
  0

proc getTickDelay(self: FireBlock): int32 {.impl: "fireblock_getTickDelay".} =
  30

proc tick(self: FireBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "fireblock_tick".} =
  let airBlock = FullBlock(id: BlockID(value: 0), data: 0)
  template rules: untyped = region.getLevel2().getGameRules()
  if not rules.getBool(GameRules.DO_FIRE_TICK):
    return
  let under = region.getBlockAndData(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  let infiniburn = under.getBlock().isInfiniburnBlock(int32(under.data))
  if not self.mayPlace(region, pos):
    discard region.setBlockAndData(pos, airBlock, 3, nil)
  if rules.hasRule(GameRules.ALLOW_DESTRUCTIVE_OBJECTS) and not rules.getBool(GameRules.ALLOW_DESTRUCTIVE_OBJECTS):
    discard region.removeBlock(pos)
    return
  let weather = region.getDimension2().getWeather()
  if not infiniburn and weather.isRaining():
    if weather.isRainingAt(region, pos) or
        weather.isRainingAt(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)) or
        weather.isRainingAt(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)) or
        weather.isRainingAt(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)) or
        weather.isRainingAt(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)):
      discard region.removeBlock(pos)
      return
  var cur = region.getBlockAndData(pos)
  let st = self.getBlockState(BlockStateBlockStates(1))
  var age = stateValue(st, cur.data)
  if age < 15 and not infiniburn:
    age = age + (random.genrand_int32() mod 3 shr 1)
    cur.data = (not uint8(st.getMask() and 0xff) and cur.data) or uint8((age shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)
    discard region.setBlockAndData(pos, cur, 4, nil)
  let queue = region.getTickQueue(pos)
  if not queue[].isInstaticking():
    if not queue[].hasTickNextTick(pos, self.blockId):
      let u = random.genrand_int32()
      queue[].add(region, pos, self.blockId, int32(u + 0x1e - (u div 10) * 10), 0)
  if not infiniburn:
    if not self.isValidFireLocation(region, pos):
      let solid = region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
      if age < 4 and solid:
        return
      discard region.setBlockAndData(pos, airBlock, 3, nil)
      return
    let belowId = region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
    if age == 15 and self.flameOdds[belowId.value] <= 0 and (random.genrand_int32() and 3) == 0:
      discard region.setBlockAndData(pos, airBlock, 3, nil)
      return
  let humid = region.isHumidAt(pos)
  let humidAdj = if humid: -50'i32 else: 0'i32
  let side = humidAdj + 300
  let vert = humidAdj + 0xfa
  discard self.checkBurn(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), side, random, int32(age))
  discard self.checkBurn(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), side, random, int32(age))
  discard self.checkBurn(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), vert, random, int32(age))
  discard self.checkBurn(region, BlockPos(x: pos.x, y: pos.y + 1, z: pos.z), vert, random, int32(age))
  discard self.checkBurn(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), side, random, int32(age))
  discard self.checkBurn(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), side, random, int32(age))
  for lx in -1'i32 .. 1:
    for lz in -1'i32 .. 1:
      for ly in -1'i32 .. 4:
        if lx == 0 and lz == 0 and ly == 0:
          continue
        let chance = if ly > 1: uint32(100 * ly) else: 100'u32
        let np = BlockPos(x: pos.x + lx, y: pos.y + ly, z: pos.z + lz)
        let odds = self.getFireOdds(region, np)
        if odds > 0:
          let diff = uint32(int32(region.getLevel2().getDifficulty()))
          let extra = if diff > 3: 0'i32 else: int32(diff * 7)
          var v = (odds + 0x28 + extra) div int32(age + 0x1e)
          if humid:
            v = v div 2
          if v > 0:
            var r = 0'u32
            if chance != 0:
              r = random.genrand_int32() mod chance
            if int32(r) <= v:
              let raining = weather.isRainingAt(region, np) or
                weather.isRainingAt(region, BlockPos(x: np.x - 1, y: np.y, z: np.z)) or
                weather.isRainingAt(region, BlockPos(x: np.x + 1, y: np.y, z: np.z)) or
                weather.isRainingAt(region, BlockPos(x: np.x, y: np.y, z: np.z - 1)) or
                weather.isRainingAt(region, BlockPos(x: np.x, y: np.y, z: np.z + 1))
              if not (raining and weather.isRaining()):
                discard region.setBlockAndData(np, cur, 3, nil)

proc isValidFireLocation(self: FireBlock, region: BlockSource, pos: BlockPos): bool {.impl: "fireblock_isValidFireLocation".} =
  self.canBurn(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)) or
    self.canBurn(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)) or
    self.canBurn(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)) or
    self.canBurn(region, BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)) or
    self.canBurn(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)) or
    self.canBurn(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1))

proc canBurn(self: FireBlock, region: BlockSource, pos: BlockPos): bool {.impl: "fireblock_canBurn".} =
  self.flameOdds[region.getBlockID(pos).value] > 0

proc checkBurn(self: FireBlock, region: BlockSource, pos: BlockPos, chance: int32, random: var Random, age: int32): int32 {.impl: "fireblock_checkBurn".} =
  let id = region.getBlockID(pos)
  let burn = self.burnOdds[id.value]
  var r = 0'u32
  var ret = uint32(id.value)
  if chance != 0:
    let u = random.genrand_int32()
    ret = u div uint32(chance)
    r = u mod uint32(chance)
  if burn <= int32(r):
    return int32(ret)
  let tntId = Block.mTNT.blockId.value
  let idHere = region.getBlockID(pos)
  let weather = region.getDimension2().getWeather()
  let m = uint32(age) + 10'u32
  if (m == 0 or int32(random.genrand_int32() mod m) < 5) and not weather.isRainingAt(region, pos):
    let v = int32((random.genrand_int32() mod 5) shr 2) + age
    let n = if v < 0x10: v else: 0xf'i32
    let st = self.getBlockState(BlockStateBlockStates(1))
    discard st.getMask()
    discard region.setBlockAndData(pos, self.blockId, uint8((uint32(n) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff), 3, nil)
  else:
    discard region.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)
  if idHere.value == tntId:
    Block.mTNT.destroy(region, pos, 1, nil)
  int32(tntId)

proc getFireOdds(self: FireBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "fireblock_getFireOdds".} =
  if not region.isEmptyBlock(pos):
    return 0
  var m = max(0'i32, self.flameOdds[region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).value])
  m = max(m, self.flameOdds[region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).value])
  m = max(m, self.flameOdds[region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value])
  m = max(m, self.flameOdds[region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value])
  m = max(m, self.flameOdds[region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)).value])
  m = max(m, self.flameOdds[region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)).value])
  m
proc flameRand(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc flameRandNeg(random: var Random): float32 =
  float32((0'f64 - float64(random.genrand_int32())) * 2.3283064365386963e-10)

proc animateTick(self: FireBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "fireblock_animateTick".} =
  let level = region.getLevel2()
  level.playSound(LevelSoundEvent(0x2e), initVec3(pos), -1, EntityType(1), false, false)
  let below = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
  if not region.isSolidBlockingBlock(below) and self.flameOdds[region.getBlockID(below).value] <= 0:
    if self.flameOdds[region.getBlockID(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)).value] > 0:
      for i in 0 ..< 2:
        let x = flameRand(random) * 0.1'f32 + float32(pos.x)
        let y = flameRand(random) + float32(pos.y)
        let z = flameRand(random) + float32(pos.z)
        discard level.addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3(x: 0, y: 0, z: 0), 0xfa)
    if self.flameOdds[region.getBlockID(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)).value] > 0:
      for i in 0 ..< 2:
        let x = flameRandNeg(random) * 0.1'f32 + float32(pos.x + 1)
        let y = flameRand(random) + float32(pos.y)
        let z = flameRand(random) + float32(pos.z)
        discard level.addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3(x: 0, y: 0, z: 0), 0xfa)
    if self.flameOdds[region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)).value] > 0:
      for i in 0 ..< 2:
        let x = flameRand(random) + float32(pos.x)
        let y = flameRand(random) + float32(pos.y)
        let z = flameRand(random) * 0.1'f32 + float32(pos.z)
        discard level.addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3(x: 0, y: 0, z: 0), 0xfa)
    if self.flameOdds[region.getBlockID(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)).value] > 0:
      for i in 0 ..< 2:
        let x = flameRand(random) + float32(pos.x)
        let y = flameRand(random) + float32(pos.y)
        let z = flameRandNeg(random) * 0.1'f32 + float32(pos.z + 1)
        discard level.addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3(x: 0, y: 0, z: 0), 0xfa)
    if self.flameOdds[region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value] < 1:
      return
    for i in 0 ..< 2:
      let x = flameRand(random) + float32(pos.x)
      let y = flameRandNeg(random) * 0.1'f32 + float32(pos.y + 1)
      let z = flameRand(random) + float32(pos.z)
      discard level.addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3(x: 0, y: 0, z: 0), 0xfa)
    return
  for i in 0 ..< 3:
    let x = flameRand(random) + float32(pos.x)
    let y = (flameRand(random) * 0.5'f32 + 0.5'f32) + float32(pos.y)
    let z = flameRand(random) + float32(pos.z)
    discard level.addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3.ZERO, 0xfa)

proc mayPick(self: FireBlock): bool {.impl: "fireblock_mayPick".} =
  false

proc getFlammability(self: FireBlock, region: BlockSource, pos: BlockPos, current: int32): int32 {.impl: "fireblock_getFlammability".} =
  max(current, self.flameOdds[region.getBlockID(pos).value])

proc mayPlace(self: FireBlock, region: BlockSource, pos: BlockPos): bool {.impl: "fireblock_mayPlace".} =
  if region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)):
    return true
  self.isValidFireLocation(region, pos)

proc neighborChanged(self: FireBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "fireblock_neighborChanged".} =
  if not region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)):
    if not self.isValidFireLocation(region, pos):
      discard region.setBlock(pos, BlockID(value: 0), 3)

proc onPlace(self: FireBlock, region: BlockSource, pos: BlockPos) {.impl: "fireblock_onPlace".} =
  let dim = region.getDimension2()
  if (dim.getId() == DimensionId.Overworld or dim.getId() == DimensionId.Nether) and
      PortalBlock(Block.mPortal).trySpawnPortal(region, pos):
    return
  if not region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)) and not self.isValidFireLocation(region, pos):
    discard region.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)
    return
  region.getTickQueue(pos)[].add(region, pos, self.blockId, 0x1e, 0)

proc ignite(self: FireBlock, region: BlockSource, pos: BlockPos) {.impl: "fireblock_ignite".} =
  let neighbours = [BlockPos(x: pos.x, y: pos.y + 1, z: pos.z), BlockPos(x: pos.x - 1, y: pos.y, z: pos.z),
    BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), BlockPos(x: pos.x, y: pos.y, z: pos.z - 1),
    BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)]
  for n in neighbours:
    let id = region.getBlockID(n)
    if id.value == self.blockId.value:
      return
    if id.value == 0:
      discard region.setBlock(n, self.blockId, 3)
      return
  discard region.setBlock(pos, self.blockId, 3)

proc tryIgnite(self: FireBlock, region: BlockSource, pos: BlockPos): bool {.impl: "fireblock_tryIgnite".} =
  let id = region.getBlockID(pos)
  if id.value == self.blockId.value:
    return true
  if id.value == 0:
    discard region.setBlock(pos, self.blockId, 3)
    return true
  false

proc canBeSilkTouched(self: FireBlock): bool {.impl: "fireblock_canBeSilkTouched".} =
  false

proc destruct(self: FireBlock) {.impl: "fireblock_destruct".} =
  Block_destruct(self)
