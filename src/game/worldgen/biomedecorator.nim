import gamemath
import api
import game/worldgen/worldgentypes

proc s16(v: int32): int32 {.inline.} =
  int32(cast[int16](cast[uint16](cast[uint32](v) and 0xffff'u32)))

proc plainFeature[T: Feature](f: T): Feature =
  construct(Feature(f), nil)
  f

proc construct(self: BiomeDecorator) {.impl: "biomedecorator_construct".} =
  self.flowerCount = 2
  self.grassCount = 1
  self.mushroomCount = 0
  self.deadBushCount = 0
  self.cactusCount = 0
  self.reedsCount = 0
  self.gravelCount = 1
  self.sandCount = 3
  self.clayCount = 1
  self.hugeMushroomCount = 0
  self.unkfc = true
  self.clayFeature = newClayFeature(4)
  self.sandFeature = newSandFeature(Block.mSand.blockId, 7)
  self.gravelFeature = newSandFeature(Block.mGravel.blockId, 6)
  self.ore10 = newOreFeature(Block.mDirt.blockId, 0x21)
  self.ore14 = newOreFeature(Block.mGravel.blockId, 0x21)
  self.ore18 = newOreFeature(Block.mStone.blockId, 1, 0x21)
  self.ore1c = newOreFeature(Block.mStone.blockId, 3, 0x21)
  self.ore20 = newOreFeature(Block.mStone.blockId, 5, 0x21)
  self.ore24 = newOreFeature(Block.mCoalOre.blockId, 0x11)
  self.ore28 = newOreFeature(Block.mIronOre.blockId, 9)
  self.ore2c = newOreFeature(Block.mGoldOre.blockId, 9)
  self.ore30 = newOreFeature(Block.mRedStoneOre.blockId, 8)
  self.ore34 = newOreFeature(Block.mDiamondOre.blockId, 8)
  self.ore38 = newOreFeature(Block.mLapisOre.blockId, 7)
  self.flower3c = newFlowerFeature(Block.mYellowFlower.blockId)
  self.flower40 = newFlowerFeature(Block.mBrownMushroom.blockId)
  self.flower44 = newFlowerFeature(Block.mRedMushroom.blockId)
  self.hugeMushroomFeature = newHugeMushroomFeature()
  self.unk4c = plainFeature(ReedsFeature())
  self.unk50 = plainFeature(CactusFeature())
  self.unk54 = plainFeature(WaterlilyFeature())
  self.unk58 = plainFeature(PumpkinFeature())
  self.spring60 = newSpringFeature(Block.mFlowingWater.blockId)
  self.spring5c = newSpringFeature(Block.mFlowingLava.blockId)
  self.unk64 = plainFeature(DeadBushFeature())
  self.unk68 = plainFeature(DesertWellFeature())
  self.unk6c = plainFeature(FossilFeature())
  let oak = OakFeature()
  construct(TreeFeature(oak), nil, 0, 0, false)
  self.oakFeature = oak
  self.spruceFeature = newSpruceFeature(nil)
  self.birchFeature = newBirchFeature(nil, false)
  self.roofTreeFeature = newRoofTreeFeature(nil)
  self.unk80 = plainFeature(DoublePlantFeature())
  self.pineFeature = newPineFeature(nil)
  self.megaPineFeature = newMegaPineTreeFeature(nil, false)
  self.megaSpruceFeature = newMegaPineTreeFeature(nil, true)
  self.tallGrassFeature = newTallGrassFeature(Block.mTallgrass.blockId, 1)
  self.fernFeature = newTallGrassFeature(Block.mTallgrass.blockId, 2)
  self.fancyTreeFeature = newFancyTreeFeature(nil)
  self.blockBlobFeature = newBlockBlobFeature(Block.mMossyCobblestone.blockId, 0)
  self.swampTreeFeature = newSwampTreeFeature()
  self.unka4 = plainFeature(IceSpikeFeature())
  self.icePatchFeature = newIcePatchFeature(4)
  self.groundBushFeature = newGroundBushFeature(3, 3)
  self.jungleTreeFeature = newJungleTreeFeature(nil)
  self.megaJungleTreeFeature = newMegaJungleTreeFeature(nil, 10, 0x14, 3, 3)
  self.unkb8 = plainFeature(MelonFeature())
  self.unkbc = plainFeature(VinesFeature())
  self.savannaTreeFeature = newSavannaTreeFeature(nil)
  self.superBirchFeature = newBirchFeature(nil, true)

proc destruct(self: BiomeDecorator) {.impl: "biomedecorator_destruct".} =
  discard

proc getRandomHeight(self: BiomeDecorator, dx: int32, dz: int32, region: BlockSource, random: var Random, origin: BlockPos): uint32 {.impl: "biomedecorator_getRandomHeight".} =
  let h = s16(region.getHeightmap(origin.x + dx, origin.z + dz))
  if h != 0:
    result = random.genrand_int32() mod cast[uint32](h * 2)

proc placeFeature(self: BiomeDecorator, region: BlockSource, feature: Feature, pos: BlockPos, random: var Random) {.impl: "biomedecorator_placeFeature".} =
  if region != nil:
    discard feature.place(region, pos, random)

proc getRandomSurfacePosition(self: BiomeDecorator, region: BlockSource, origin: BlockPos, random: var Random): BlockPos {.impl: "biomedecorator_getRandomSurfacePosition".} =
  let rz = random.genrand_int32()
  let rx = random.genrand_int32()
  result = BlockPos(x: cast[int32](rx and 0xf) + origin.x, y: 0, z: cast[int32](rz and 0xf) + origin.z)
  let h = int32(region.getHeightmap(result))
  if h != 0:
    result.y = cast[int32](random.genrand_int32() mod cast[uint32](h))

proc getRandomTreePosition(self: BiomeDecorator, region: BlockSource, origin: BlockPos, random: var Random): BlockPos {.impl: "biomedecorator_getRandomTreePosition".} =
  let rz = random.genrand_int32()
  let rx = random.genrand_int32()
  result = BlockPos(x: origin.x + 1 + cast[int32](rx mod 0xe), y: 0, z: origin.z + 1 + cast[int32](rz mod 0xe))
  result.y = int32(region.getHeightmap(result))

proc getRandomSolidPosition(self: BiomeDecorator, region: BlockSource, origin: BlockPos, random: var Random): BlockPos {.impl: "biomedecorator_getRandomSolidPosition".} =
  let rz = random.genrand_int32()
  let rx = random.genrand_int32()
  result = BlockPos(x: cast[int32](rx and 0xf) + origin.x, y: 0, z: cast[int32](rz and 0xf) + origin.z)
  let h = int32(region.getAboveTopSolidBlock(result, false, false))
  if h != 0:
    result.y = cast[int32](random.genrand_int32() mod cast[uint32](h))

proc randomColumn(region: BlockSource, random: var Random, origin: BlockPos): BlockPos =
  let rx = cast[int32](random.genrand_int32() and 0xf)
  let rz = cast[int32](random.genrand_int32() and 0xf)
  let h = s16(region.getHeightmap(origin.x + rx, origin.z + rz))
  var yr = 0'u32
  if h != 0:
    yr = random.genrand_int32() mod cast[uint32](h * 2)
  BlockPos(x: rx + origin.x, y: cast[int32](yr) + origin.y, z: rz + origin.z)

proc decorate(self: BiomeDecorator, region: BlockSource, random: var Random, biome: Biome, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "biomedecorator_decorate".} =
  self.decorateOres(region, random, origin)
  template topSolid(count: int32, feature: Feature) =
    var i = 0'i32
    while i < count:
      let x = cast[int32](random.genrand_int32() and 0xf) + origin.x
      let z = cast[int32](random.genrand_int32() and 0xf) + origin.z
      let y = s16(region.getAboveTopSolidBlock(x, z, false, false))
      self.placeFeature(region, feature, BlockPos(x: x, y: y, z: z), random)
      i = i + 1
  topSolid(self.sandCount, self.sandFeature)
  topSolid(self.clayCount, self.clayFeature)
  topSolid(self.gravelCount, self.gravelFeature)
  var grass = self.grassCount
  block trees:
    if 0.0'f32 >= self.treeCount:
      break trees
    let r = random.genrand_int32()
    let tc = self.treeCount
    var n: int32
    if r mod 10 == 0:
      n = ftoi(random.nextFloat() * tc)

      grass = Biome.plains.decorator.grassCount
    elif tc >= 1.0'f32:
      let whole = ftoi(tc)
      let v = cast[int32](random.genrand_int32() mod 10) - 7
      n = (if v < 0: 0'i32 else: v) + whole
    elif tc > 0.0'f32:
      n = if not (random.nextFloat() >= self.treeCount): 1 else: 0
    else:
      break trees
    while n > 0:
      let feature = biome.getTreeFeature(addr random)
      if feature != nil:
        let rz = random.genrand_int32()
        let rx = random.genrand_int32()
        var p = BlockPos(x: origin.x + 1 + cast[int32](rx mod 0xe), y: 0, z: origin.z + 1 + cast[int32](rz mod 0xe))
        p.y = int32(region.getHeightmap(p))
        self.placeFeature(region, feature, p, random)
        if not legacy:
          let tall = newTallGrassFeature(Block.mTallgrass.blockId, 1)
          discard tall.place(region, p, random, 0x17, 3)
      n = n - 1
  topSolid(self.hugeMushroomCount, self.hugeMushroomFeature)
  block flowers:
    var i = 0'i32
    while i < self.flowerCount:
      let rx = cast[int32](random.genrand_int32() and 0xf)
      let rz = cast[int32](random.genrand_int32() and 0xf)
      let top = region.getHeightmapPos(BlockPos(x: origin.x + rx, y: origin.y, z: origin.z + rz))
      var yr = 0'u32
      if cast[uint32](top.y + 0x20) != 0:
        yr = random.genrand_int32() mod cast[uint32](top.y + 0x20)
      let p = BlockPos(x: rx + origin.x, y: cast[int32](yr) + origin.y, z: rz + origin.z)
      let flower = biome.getRandomFlowerTypeAndData(random, p)
      if region.getMaterial(p) != Material.getMaterial(MaterialType(0)):
        discard FlowerFeature(self.flower3c).placeFlower(region, p, flower, random)
      i = i + 1
  if grass > 0 and not legacy:
    var i = 0'i32
    while i < grass:
      let p = randomColumn(region, random, origin)
      let feature = biome.getGrassFeature(addr random)
      self.placeFeature(region, feature, p, random)
      i = i + 1
  block deadBush:
    var n = self.deadBushCount
    while n != 0:
      let p = randomColumn(region, random, origin)
      self.placeFeature(region, self.unk64, p, random)
      n = n - 1
  block waterlily:
    let count = self.waterlilyCount
    var i = 0'i32
    while i != count:
      var p = randomColumn(region, random, origin)
      if p.y > 0:
        while true:
          let below = BlockPos(x: p.x, y: p.y - 1, z: p.z)
          if not region.isEmptyBlock(below): break
          p = below
          if not (0 < p.y): break
      self.placeFeature(region, self.unk54, p, random)
      i = i + 1
  block mushrooms:
    var n = self.mushroomCount
    var brown = (random.genrand_int32() and 3) == 0
    while n != 0:
      if brown:
        let rx = cast[int32](random.genrand_int32() and 0xf)
        let rz = cast[int32](random.genrand_int32() and 0xf)
        let p = region.getHeightmapPos(BlockPos(x: rx + origin.x, y: origin.y, z: rz + origin.z))
        self.placeFeature(region, self.flower40, p, random)
      if (random.genrand_int32() and 7) == 0:
        let p = randomColumn(region, random, origin)
        self.placeFeature(region, self.flower44, p, random)
      brown = (random.genrand_int32() and 3) == 0
      n = n - 1
    if brown:
      let p = randomColumn(region, random, origin)
      self.placeFeature(region, self.flower40, p, random)
    if (random.genrand_int32() and 7) == 0:
      let p = randomColumn(region, random, origin)
      self.placeFeature(region, self.flower44, p, random)
  block reeds:
    var n = self.reedsCount
    while n != 0:
      let p = randomColumn(region, random, origin)
      self.placeFeature(region, self.unk4c, p, random)
      n = n - 1
  var r = random.genrand_int32()
  for i in 0 ..< 10:
    let rx = cast[int32](r and 0xf)
    let rz = cast[int32](random.genrand_int32() and 0xf)
    let h = s16(region.getHeightmap(origin.x + rx, origin.z + rz))
    var yr = 0'u32
    if h != 0:
      yr = random.genrand_int32() mod cast[uint32](h * 2)
    self.placeFeature(region, self.unk4c, BlockPos(x: rx + origin.x, y: cast[int32](yr) + origin.y, z: rz + origin.z), random)
    r = random.genrand_int32()
  if (r and 0x1f) == 0:
    let p = self.getRandomSurfacePosition(region, origin, random)
    self.placeFeature(region, self.unk58, p, random)
  block cactus:
    var n = self.cactusCount
    while n != 0:
      let p = randomColumn(region, random, origin)
      self.placeFeature(region, self.unk50, p, random)
      n = n - 1
  let v = initVec3(origin)
  let dist = sqrt((v.z * v.z + v.x * v.x) + v.y * v.y)
  if dist > depthScale:
    if (random.genrand_int32() and 3) != 0:

      self.unkfc = false
  if self.unkfc:
    for i in 0 ..< 0x32:
      let rz = random.genrand_int32()
      let r2 = random.genrand_int32()
      let r3 = random.genrand_int32()
      let rx = random.genrand_int32()
      let p = BlockPos(x: cast[int32](rx and 0xf) + origin.x,
        y: cast[int32](r3 mod (r2 mod 0x78 + 8)) + origin.y,
        z: cast[int32](rz and 0xf) + origin.z)
      self.placeFeature(region, self.spring60, p, random)
    for i in 0 ..< 0x14:
      let rz = random.genrand_int32()
      let r2 = random.genrand_int32()
      let r3 = random.genrand_int32()
      let r4 = random.genrand_int32()
      let rx = random.genrand_int32()
      let p = BlockPos(x: cast[int32](rx and 0xf) + origin.x,
        y: cast[int32](r4 mod (r3 mod (r2 mod 0x70 + 8) + 8)) + origin.y,
        z: cast[int32](rz and 0xf) + origin.z)
      self.placeFeature(region, self.spring5c, p, random)

proc decorateDepthSpan(self: BiomeDecorator, region: BlockSource, random: var Random, origin: BlockPos, count: int32, feature: Feature, minY: int32, maxY: int32) {.impl: "biomedecorator_decorateDepthSpan".} =
  if feature == nil or count == 0:
    return
  var n = count
  if maxY - minY == 0:
    while true:
      let rz = random.genrand_int32()
      let rx = random.genrand_int32()
      let p = BlockPos(x: cast[int32](rx and 0xf) + origin.x, y: origin.y + maxY, z: cast[int32](rz and 0xf) + origin.z)
      if region != nil:
        discard feature.place(region, p, random)
      n = n - 1
      if n == 0: break
  elif region == nil:
    while true:
      discard random.genrand_int32()
      discard random.genrand_int32()
      discard random.genrand_int32()
      n = n - 1
      if n == 0: break
  else:
    while true:
      let rz = random.genrand_int32()
      let ry = random.genrand_int32()
      let rx = random.genrand_int32()
      let p = BlockPos(x: cast[int32](rx and 0xf) + origin.x,
        y: cast[int32](ry mod cast[uint32](maxY - minY)) + minY + origin.y,
        z: cast[int32](rz and 0xf) + origin.z)
      discard feature.place(region, p, random)
      n = n - 1
      if n == 0: break

proc decorateDepthAverage(self: BiomeDecorator, region: BlockSource, random: var Random, origin: BlockPos, count: int32, feature: Feature, average: int32, spread: int32) {.impl: "biomedecorator_decorateDepthAverage".} =
  if feature == nil or count == 0:
    return
  var n = count
  if spread == 0:
    while true:
      let rz = random.genrand_int32()
      let rx = random.genrand_int32()
      let p = BlockPos(x: cast[int32](rx and 0xf) + origin.x, y: origin.y + (average - spread), z: cast[int32](rz and 0xf) + origin.z)
      if region != nil:
        discard feature.place(region, p, random)
      n = n - 1
      if n == 0: break
  elif region == nil:
    while true:
      discard random.genrand_int32()
      discard random.genrand_int32()
      discard random.genrand_int32()
      discard random.genrand_int32()
      n = n - 1
      if n == 0: break
  else:
    while true:
      let rz = random.genrand_int32()
      let r2 = random.genrand_int32()
      let r3 = random.genrand_int32()
      let rx = random.genrand_int32()
      let p = BlockPos(x: cast[int32](rx and 0xf) + origin.x,
        y: cast[int32](r2 mod cast[uint32](spread)) + (average - spread) + cast[int32](r3 mod cast[uint32](spread)) + origin.y,
        z: cast[int32](rz and 0xf) + origin.z)
      discard feature.place(region, p, random)
      n = n - 1
      if n == 0: break

proc decorateOres(self: BiomeDecorator, region: BlockSource, random: var Random, origin: BlockPos) {.impl: "biomedecorator_decorateOres".} =
  self.decorateDepthSpan(region, random, origin, 10, self.ore10, 0, 0x80)
  self.decorateDepthSpan(region, random, origin, 8, self.ore14, 0, 0x80)
  if (random.genrand_int32() and 0xf) == 0:
    self.decorateDepthSpan(region, random, origin, 0x50, self.ore14, 0, 0x32)
  self.decorateDepthSpan(region, random, origin, 10, self.ore1c, 0, 0x50)
  self.decorateDepthSpan(region, random, origin, 10, self.ore18, 0, 0x50)
  self.decorateDepthSpan(region, random, origin, 10, self.ore20, 0, 0x50)
  self.decorateDepthSpan(region, random, origin, 0x14, self.ore24, 0, 0x80)
  self.decorateDepthSpan(region, random, origin, 0x14, self.ore28, 0, 0x40)
  self.decorateDepthSpan(region, random, origin, 2, self.ore2c, 0, 0x20)
  self.decorateDepthSpan(region, random, origin, 8, self.ore30, 0, 0x10)
  self.decorateDepthSpan(region, random, origin, 1, self.ore34, 0, 0x10)
  self.decorateDepthAverage(region, random, origin, 1, self.ore38, 0x10, 0x10)
