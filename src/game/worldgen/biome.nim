import api
import game/worldgen/worldgentypes

proc reg(slot: var Biome, b: Biome, color: int32, name: string): Biome =
  slot = b
  b.setColor(color)
  discard b.setName(name)
  b

proc newPlainBiome(id: int32): Biome =
  let b = RiverBiome()
  construct(Biome(b), id, BiomeBiomeType(12), nil)
  b.creatures.setLen(0)
  b

proc initBiomes(T: typedesc[Biome]) {.impl: "biome_initBiomes".} =
  var b = reg(Biome.ocean, newOceanBiome(0), 0x70, "Ocean")
  b.setDepthAndScale(Biome.HEIGHTS_OCEAN)
  b = reg(Biome.plains, newPlainsBiome(1), 0x8db360, "Plains")
  b = reg(Biome.desert, newDesertBiome(2), 0xfa9418, "Desert")
  b.setNoRain()
  b.setTemperatureAndDownfall(2.0, 0.0)
  b.setDepthAndScale(Biome.HEIGHTS_LOWLANDS)
  b = reg(Biome.extremeHills, newExtremeHillsBiome(3, false), 0x606060, "Extreme Hills")
  b.setDepthAndScale(Biome.HEIGHTS_EXTREME)
  b.setTemperatureAndDownfall(0.20000000298023224'f32, 0.30000001192092896'f32)
  b = reg(Biome.forest, newForestBiome(4, 0), 0x56621, "Forest")
  b = reg(Biome.taiga, newTaigaBiome(5, 0), 0xb6659, "Taiga")
  b.setLeafColor(0x4eba31)
  b.setTemperatureAndDownfall(0.25, 0.800000011920929'f32)
  b = reg(Biome.swampland, newSwampBiome(6), 0x7f9b2, "Swampland")
  b.setLeafColor(0x8baf48)
  b.setDepthAndScale(Biome.HEIGHTS_SWAMPLAND)
  b.setTemperatureAndDownfall(0.800000011920929'f32, 0.5)
  b = reg(Biome.river, newPlainBiome(7), 0xff, "River")
  b.setDepthAndScale(Biome.HEIGHTS_RIVER)
  b = reg(Biome.hell, newHellBiome(8), 0xff0000, "Hell")
  b.setNoRain()
  b.setTemperatureAndDownfall(2.0, 0.0)
  b = reg(Biome.sky, newTheEndBiome(9), 0x8080ff, "Sky")
  b.setNoRain()
  b = reg(Biome.frozenOcean, newOceanBiome(10), 0x9090a0, "FrozenOcean")
  discard b.setSnowAccumulation(0.125, 0.25)
  b.setDepthAndScale(Biome.HEIGHTS_OCEAN)
  b.setTemperatureAndDownfall(0.0, 0.5)
  b = reg(Biome.frozenRiver, newPlainBiome(11), 0xa0a0ff, "FrozenRiver")
  discard b.setSnowAccumulation(0.125, 0.25)
  b.setDepthAndScale(Biome.HEIGHTS_RIVER)
  b.setTemperatureAndDownfall(0.0, 0.5)
  b = reg(Biome.iceFlats, newIceBiome(12, false), 0xffffff, "Ice Plains")
  discard b.setSnowAccumulation(0.25, 1.0)
  b.setTemperatureAndDownfall(0.0, 0.5)
  b.setDepthAndScale(Biome.HEIGHTS_LOWLANDS)
  b = reg(Biome.iceMountains, newIceBiome(13, false), 0xa0a0a0, "Ice Mountains")
  discard b.setSnowAccumulation(0.375, 1.5)
  b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
  b.setTemperatureAndDownfall(0.0, 0.5)
  b = reg(Biome.mushroomIsland, newMushroomIslandBiome(14), 0xff00ff, "MushroomIsland")
  b.setTemperatureAndDownfall(0.8999999761581421'f32, 1.0)
  b.setDepthAndScale(Biome.HEIGHTS_MUSHROOM)
  b = reg(Biome.mushroomIslandShore, newMushroomIslandBiome(15), 0xa000ff, "MushroomIslandShore")
  b.setTemperatureAndDownfall(0.8999999761581421'f32, 1.0)
  b.setDepthAndScale(Biome.HEIGHTS_BEACH)
  b = reg(Biome.beaches, newBeachBiome(16), 0xfade55, "Beach")
  b.setTemperatureAndDownfall(0.800000011920929'f32, 0.4000000059604645'f32)
  b.setDepthAndScale(Biome.HEIGHTS_BEACH)
  b = reg(Biome.desertHills, newDesertBiome(17), 0xd25f12, "DesertHills")
  b.setNoRain()
  b.setTemperatureAndDownfall(2.0, 0.0)
  b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
  b = reg(Biome.forestHills, newForestBiome(18, 0), 0x22551c, "ForestHills")
  b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
  b = reg(Biome.taigaHills, newTaigaBiome(19, 0), 0x163933, "TaigaHills")
  b.setLeafColor(0x4eba31)
  b.setTemperatureAndDownfall(0.25, 0.800000011920929'f32)
  b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
  b = reg(Biome.smallerExtremeHills, newExtremeHillsBiome(20, true), 0x72789a, "Extreme Hills Edge")
  b.scale = 0.800000011920929'f32 * Biome.HEIGHTS_EXTREME.scale
  b.depth = Biome.HEIGHTS_EXTREME.depth * 0.800000011920929'f32
  b.setTemperatureAndDownfall(0.20000000298023224'f32, 0.30000001192092896'f32)
  b = reg(Biome.jungle, newJungleBiome(21, false), 0x537b09, "Jungle")
  b.setLeafColor(0x537b09)
  b.setTemperatureAndDownfall(0.949999988079071'f32, 0.8999999761581421'f32)
  b = reg(Biome.jungleHills, newJungleBiome(22, false), 0x2c4205, "JungleHills")
  b.setLeafColor(0x537b09)
  b.setTemperatureAndDownfall(0.949999988079071'f32, 0.8999999761581421'f32)
  b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
  b = reg(Biome.jungleEdge, newJungleBiome(23, true), 0x628b17, "JungleEdge")
  b.setLeafColor(0x537b09)
  b.setTemperatureAndDownfall(0.949999988079071'f32, 0.800000011920929'f32)
  b = reg(Biome.deepOcean, newOceanBiome(24), 0x30, "Deep Ocean")
  b.setDepthAndScale(Biome.HEIGHTS_DEEP_OCEAN)
  b = reg(Biome.stoneBeach, newStoneBeachBiome(25), 0xa2a284, "Stone Beach")
  b.setTemperatureAndDownfall(0.20000000298023224'f32, 0.30000001192092896'f32)
  b.setDepthAndScale(Biome.HEIGHTS_STONE_BEACH)
  b = reg(Biome.coldBeach, newBeachBiome(26), 0xfaf0c0, "Cold Beach")
  b.setTemperatureAndDownfall(0.05000000074505806'f32, 0.30000001192092896'f32)
  b.setDepthAndScale(Biome.HEIGHTS_BEACH)
  discard b.setSnowAccumulation(0.125, 0.25)
  b = reg(Biome.birchForest, newForestBiome(27, 2), 0x307444, "Birch Forest")
  b = reg(Biome.birchForestHills, newForestBiome(28, 2), 0x1f5f32, "Birch Forest Hills")
  b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
  b = reg(Biome.roofedForest, newForestBiome(29, 3), 0x40511a, "Roofed Forest")
  b = reg(Biome.taigaCold, newTaigaBiome(30, 0), 0x31554a, "Cold Taiga")
  b.setLeafColor(0x4eba31)
  discard b.setSnowAccumulation(0.125, 0.5)
  b.setTemperatureAndDownfall(-0.5, 0.4000000059604645'f32)
  b.setDepthAndScale(Biome.HEIGHTS_TAIGA)
  b.oddColor = 0xffffff
  b = reg(Biome.taigaColdHills, newTaigaBiome(31, 0), 0x243f36, "Cold Taiga Hills")
  b.setLeafColor(0x4eba31)
  discard b.setSnowAccumulation(0.125, 0.5)
  b.setTemperatureAndDownfall(-0.5, 0.4000000059604645'f32)
  b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
  b.oddColor = 0xffffff
  b = reg(Biome.redwoodTaiga, newTaigaBiome(32, 1), 0x596651, "Mega Taiga")
  b.setLeafColor(0x4eba31)
  b.setTemperatureAndDownfall(0.30000001192092896'f32, 0.800000011920929'f32)
  b.setDepthAndScale(Biome.HEIGHTS_TAIGA)
  b = reg(Biome.redwoodTaigaHills, newTaigaBiome(33, 1), 0x454f3e, "Mega Taiga Hills")
  b.setLeafColor(0x4eba31)
  b.setTemperatureAndDownfall(0.30000001192092896'f32, 0.800000011920929'f32)
  b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
  b = reg(Biome.extremeHillsWithTrees, newExtremeHillsBiome(34, true), 0x507050, "Extreme Hills+")
  b.setDepthAndScale(Biome.HEIGHTS_EXTREME)
  b.setTemperatureAndDownfall(0.20000000298023224'f32, 0.30000001192092896'f32)
  b = reg(Biome.savanna, newSavannaBiome(35), 0xbdb25f, "Savanna")
  b.setTemperatureAndDownfall(1.2000000476837158'f32, 0.0)
  b.setNoRain()
  b.setDepthAndScale(Biome.HEIGHTS_LOWLANDS)
  b = reg(Biome.savannaRock, newSavannaBiome(36), 0xa79d64, "Savanna Plateau")
  b.setTemperatureAndDownfall(1.0, 0.0)
  b.setNoRain()
  b.setDepthAndScale(Biome.HEIGHTS_HIGHLANDS)
  b = reg(Biome.mesa, newMesaBiome(37, false, false), 0xd94515, "Mesa")
  b = reg(Biome.mesaRock, newMesaBiome(38, false, true), 0xb09765, "Mesa Plateau F")
  b = reg(Biome.mesaClearRock, newMesaBiome(39, false, false), 0xca8c65, "Mesa Plateau")
  b.setDepthAndScale(Biome.HEIGHTS_HIGHLANDS)
  template mut(dst, src: untyped) =
    dst = src.createMutatedCopy(src.id + 0x80)
  mut(Biome.plainsMutated, Biome.plains)
  mut(Biome.desertMutated, Biome.desert)
  mut(Biome.forestMutated, Biome.forest)
  mut(Biome.taigaMutated, Biome.taiga)
  mut(Biome.swamplandMutated, Biome.swampland)
  mut(Biome.iceFlatsMutated, Biome.iceFlats)
  mut(Biome.jungleMutated, Biome.jungle)
  mut(Biome.jungleEdgeMutated, Biome.jungleEdge)
  mut(Biome.taigaColdMutated, Biome.taigaCold)
  mut(Biome.savannaMutated, Biome.savanna)
  mut(Biome.savannaRockMutated, Biome.savannaRock)
  mut(Biome.mesaMutated, Biome.mesa)
  mut(Biome.mesaRockMutated, Biome.mesaRock)
  mut(Biome.mesaClearRockMutated, Biome.mesaClearRock)
  mut(Biome.birchForestMutated, Biome.birchForest)
  mut(Biome.birchForestHillsMutated, Biome.birchForestHills)
  mut(Biome.roofedForestMutated, Biome.roofedForest)
  mut(Biome.redwoodTaigaMutated, Biome.redwoodTaiga)
  mut(Biome.extremeHillsMutated, Biome.extremeHills)
  mut(Biome.extremeHillsWithTreesMutated, Biome.extremeHillsWithTrees)
  mut(Biome.redwoodTaigaHillsMutated, Biome.redwoodTaigaHills)
  discard Biome.redwoodTaigaMutated.setName("Redwood Taiga Hills M")
  Biome.DEFAULT = Biome.plains

proc setName(self: Biome, name: string): Biome {.impl: "biome_setName".} =
  self.name = name
  self

proc setDepthAndScale(self: Biome, height: BiomeBiomeHeight) {.impl: "biome_setDepthAndScale".} =
  self.depth = height.depth
  self.scale = height.scale

proc setNoRain(self: Biome) {.impl: "biome_setNoRain".} =
  self.rain = false

proc setTemperatureAndDownfall(self: Biome, temperature: float32, downfall: float32) {.impl: "biome_setTemperatureAndDownfall".} =
  self.temperature = temperature
  self.downfall = downfall

proc setLeafColor(self: Biome, color: int32) {.impl: "biome_setLeafColor".} =
  self.leafColor = color

proc setSnowAccumulation(self: Biome, accumulation: float32, maxLevel: float32): Biome {.impl: "biome_setSnowAccumulation".} =
  self.snowAccumulation = accumulation
  self.minSnowLevel = accumulation
  self.maxSnowLevel = maxLevel
  if not (0.0'f32 >= accumulation):
    self.creatures.add initMobSpawnerData(EntityType(0x1312), 4, 2, 3, nil, nil, false)
  self

proc setOddColor(self: Biome, color: int32) {.impl: "biome_setOddColor".} =
  self.oddColor = color

proc createMutatedCopy(self: Biome): Biome {.impl: "biome_createMutatedCopy".} =
  self.createMutatedCopy(self.id + 0x80)

template blk(x: untyped): Block = x

proc biomeCtorRest(self: Biome) =
  if self.decorator == nil:
    self.decorator = newBiomeDecorator()
  self.name = ""
  self.topBlock = FullBlock(id: blk(Block.mGrass).blockId, data: 0)
  self.fillerBlock.id = blk(Block.mDirt).blockId
  self.waterColor = Biome.DEFAULT_WATER_COLOR
  self.underwaterColor = Biome.DEFAULT_UNDERWATER_COLOR
  new self.surfaceNoise
  self.surfaceNoise[] = initPerlinSimplexNoise(0x929'u32, 1)
  self.creatures.add initMobSpawnerData(EntityType(0x130d), 12, 2, 3, nil, nil, false)
  self.creatures.add initMobSpawnerData(EntityType(0x130c), 10, 1, 3, nil, nil, false)
  self.creatures.add initMobSpawnerData(EntityType(0x130a), 10, 2, 4, nil, nil, false)
  self.creatures.add initMobSpawnerData(EntityType(0x130b), 8, 2, 3, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0x40b23), 100, 1, 1, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0x30b20), 80, 2, 4, nil,
    proc (r: var Random): EntityDefinitionIdentifier {.closure, raises: [].} = MobSpawnUtils.spawnZombie(r), false)
  self.monsters.add initMobSpawnerData(EntityType(0x110b22), 100, 1, 2, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0xb21), 100, 1, 2, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0xb25), 100, 1, 1, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0xb26), 10, 1, 2, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0xb2d), 5, 1, 1, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0x8113), 10, 2, 2, nil, nil, false)
  self.depth = Biome.HEIGHTS_DEFAULT.depth
  self.scale = Biome.HEIGHTS_DEFAULT.scale
  Biome.defaultTotalEnemyWeight = 0
  for m in self.monsters:
    Biome.defaultTotalEnemyWeight += m.weight
  Biome.defaultTotalFriendlyWeight = 0
  for m in self.creatures:
    Biome.defaultTotalFriendlyWeight += m.weight
  Biome.mBiomes[self.id] = self

func clamp01(v: float32): float32 {.inline.} =
  if 1.0'f32 < v: 1.0'f32 else: maxss(v, 0.0'f32)

func clampDownfall(v: float32): float32 {.inline.} =
  if 1.0'f32 < v: 1.0'f32 else: maxss(0.0'f32, v)

proc construct(self: Biome, id: int32, biomeType: BiomeBiomeType, decorator: BiomeDecorator) {.impl: "biome_construct".} =
  self.decorator = decorator
  self.leafColor = 0x4ee031
  self.temperature = 0.5
  self.downfall = 0.5
  self.snowAccumulation = 0
  self.foliageSnow = 0
  self.minSnowLevel = 0
  self.maxSnowLevel = 0.125
  self.rain = true
  self.biomeType = biomeType
  self.id = id
  biomeCtorRest(self)

proc setColor(self: Biome, color: int32) {.impl: "biome_setColor".} =
  self.setColor(color, false)

proc setColor(self: Biome, color: int32, darken: bool) {.impl: "biome_setColorV2".} =
  let abgr = cast[int32]((cast[uint32](color) shl 16) or (cast[uint32](color) and 0xff00'u32) or
    ((cast[uint32](color) shr 16) and 0xff'u32) or 0xff000000'u32)
  self.color = abgr
  self.oddColor = if darken: (color shr 1) and 0x7f7f7f else: abgr

proc clearMobs(self: Biome, creatures: bool, waterCreatures: bool, monsters: bool) {.impl: "biome_clearMobs".} =
  if creatures: self.creatures.setLen(0)
  if waterCreatures: self.waterCreatures.setLen(0)
  if monsters: self.monsters.setLen(0)

proc setSnowCovered(self: Biome): Biome {.impl: "biome_setSnowCovered".} =
  self.setSnowAccumulation(0.125, 0.5)

proc getSnowAccumulationLayers(self: Biome): int32 {.impl: "biome_getSnowAccumulationLayers".} =
  ftoi(self.snowAccumulation * 8.0'f32)

proc getTreeFeature(self: Biome, random: ptr Random): Feature {.impl: "biome_getTreeFeature".} =
  let r = random[].genrand_int32()
  if r mod 10 == 0:
    return self.decorator.fancyTreeFeature
  self.decorator.oakFeature

proc getGrassFeature(self: Biome, random: ptr Random): Feature {.impl: "biome_getGrassFeature".} =
  self.decorator.tallGrassFeature

proc getBiome(T: typedesc[Biome], id: int32): Biome {.impl: "biome_getBiome".} =
  if cast[uint32](id) > 0x100: return Biome.ocean
  if id == 0x100: return nil
  Biome.mBiomes[id]

proc getBiome(T: typedesc[Biome], id: int32, fallback: Biome): Biome {.impl: "biome_getBiomeV2".} =
  if cast[uint32](id) > 0x100: return Biome.ocean
  if id == 0x100: return fallback
  result = Biome.mBiomes[id]
  if result == nil: result = fallback

proc adjustScale(self: Biome, scale: float32): float32 {.impl: "biome_adjustScale".} =
  scale

proc adjustDepth(self: Biome, depth: float32): float32 {.impl: "biome_adjustDepth".} =
  depth

proc getSkyColor(self: Biome, temperature: float32): Color {.impl: "biome_getSkyColor".} =
  var t = temperature * 0.3333333432674408'f32
  t = maxss(t, -1.0'f32)
  t = minss(t, 1.0'f32)
  Color.fromHSB(-0.05000000074505806'f32 * t + 0.6222222447395325'f32, t * 0.10000000149011612'f32 + 0.5'f32, 1.0'f32)

proc getMobs(self: Biome, entityType: EntityType): ptr seq[MobSpawnerData] {.impl: "biome_getMobs".} =
  if EntityClassTree.isTypeInstanceOf(entityType, EntityType(0xb00)):
    return addr self.monsters
  if EntityClassTree.isTypeInstanceOf(entityType, EntityType(0x1300)):
    return addr self.creatures
  if EntityClassTree.isTypeInstanceOf(entityType, EntityType(0x2300)):
    return addr self.waterCreatures
  addr Biome.emptyMobList

proc getCreatureProbability(self: Biome): float32 {.impl: "biome_getCreatureProbability".} =
  0.08

proc getFoliageColor(self: Biome): int32 {.impl: "biome_getFoliageColor".} =
  FoliageColor.getFoliageColor(clamp01(self.getTemperature()), clampDownfall(self.downfall))

proc getDownfall(self: Biome): float32 {.impl: "biome_getDownfall".} =
  self.downfall

proc getBirchFoliageColor(self: Biome): int32 {.impl: "biome_getBirchFoliageColor".} =
  FoliageColor.getBirchColor(clamp01(self.getTemperature()), clampDownfall(self.downfall))

proc getEvergreenFoliageColor(self: Biome): int32 {.impl: "biome_getEvergreenFoliageColor".} =
  FoliageColor.getEvergreenColor(clamp01(self.getTemperature()), clampDownfall(self.downfall))

proc getMapFoliageColor(self: Biome): int32 {.impl: "biome_getMapFoliageColor".} =
  cast[int32](FoliageColor.getMapFoliageColor(clamp01(self.getTemperature()), clampDownfall(self.downfall)))

proc getMapBirchFoliageColor(self: Biome): int32 {.impl: "biome_getMapBirchFoliageColor".} =
  FoliageColor.getMapBirchColor(clamp01(self.getTemperature()), clampDownfall(self.downfall))

proc getMapEvergreenFoliageColor(self: Biome): int32 {.impl: "biome_getMapEvergreenFoliageColor".} =
  FoliageColor.getMapEvergreenColor(clamp01(self.getTemperature()), clampDownfall(self.downfall))

proc decorate(self: Biome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "biome_decorate".} =
  self.decorator.decorate(region, random, self, origin, legacy, depthScale)

proc getRandomFlowerTypeAndData(self: Biome, random: var Random, pos: BlockPos): FullBlock {.impl: "biome_getRandomFlowerTypeAndData".} =
  FullBlock(id: blk(Block.mYellowFlower).blockId, data: 0)

proc buildSurfaceAt(self: Biome, random: var Random, blocks: var BlockVolume, pos: BlockPos, noise: float32, seaLevel: int16) {.impl: "biome_buildSurfaceAt".} =
  self.buildSurfaceAtDefault(random, blocks, pos, noise, seaLevel)

proc buildSurfaceAtDefault(self: Biome, random: var Random, blocks: var BlockVolume, pos: BlockPos, noise: float32, seaLevel: int16) {.impl: "biome_buildSurfaceAtDefault".} =
  var top = self.topBlock.id.value
  var filler = self.fillerBlock.id.value
  let surf = noise * 0.3333333432674408'f32 + 3.0'f32
  var topData = self.topBlock.data
  let rf = float32(float64(random.genrand_int32()) * 2.3283064365386963e-10) * 0.25'f32
  var cp, cp2: ChunkBlockPos
  construct(cp, pos)
  construct(cp2, pos)
  let r = random.genrand_int32()
  let bedrock = blk(Block.mBedrock).blockId.value
  let stone = blk(Block.mStone).blockId.value
  let vol = addr blocks
  let blocks = cast[ptr UncheckedArray[uint8]](vol.blocks)
  let nib = cast[ptr UncheckedArray[uint8]](vol.data)
  let colBase = (int(cp2.x) * int(vol.depth) + int(cp2.z)) * int(vol.height)
  for i in 0 ..< int(r and 3) + 2:
    blocks[colBase + i] = bedrock
  var y = cast[int16](vol.height + 0xffff)
  if y <= 0: return
  let col = (int(cp.x) * int(vol.depth) + int(cp.z)) * int(vol.height)
  var b = blocks[col + int(y)]
  if b == bedrock: return
  let runDepth = ftoi(rf + surf)
  let sea = int32(seaLevel)
  var run: int32 = -1
  while true:
    if b == 0:
      run = -1
    elif b == stone:
      if run == -1:
        if runDepth < 1:
          top = 0
          topData = 0
          filler = b
        elif int32(y) < sea - 4:
          discard
        elif int32(y) <= sea + 1:
          top = self.topBlock.id.value
          topData = self.topBlock.data
          filler = self.fillerBlock.id.value
        if top == 0 and int32(y) < sea:
          if 0.15000000596046448'f32 <= self.getTemperature():
            top = blk(Block.mStillWater).blockId.value
          else:
            top = blk(Block.mIce).blockId.value
          topData = 0
        if int32(y) < sea - 1:
          if int32(y) < sea - 7 -% runDepth:
            top = 0
            filler = stone
            blocks[col + int(y)] = blk(Block.mGravel).blockId.value
          else:
            blocks[col + int(y)] = filler
        else:
          blocks[col + int(y)] = top
          let n = col + int(y)
          let old = nib[n shr 1]
          if (n and 1) == 0:
            nib[n shr 1] = (old and 0xf0) or (topData and 0x0f)
          else:
            nib[n shr 1] = (old and 0x0f) or (topData shl 4)
        run = runDepth
      elif run > 0:
        blocks[col + int(y)] = filler
        if run - 1 == 0:
          if filler == blk(Block.mSand).blockId.value:
            let r2 = random.genrand_int32()
            var extra = int32(y) - 0x3f
            if extra < 0: extra = 0
            filler = blk(Block.mSandStone).blockId.value
            run = extra + int32(r2 and 3)
          else:
            run = 0
        else:
          dec run
    dec y
    if y < 1: break
    b = blocks[col + int(y)]
    if b == bedrock: break

proc placeBedrock(self: Biome, random: var Random, blocks: var BlockVolume, pos: BlockPos) {.impl: "biome_placeBedrock".} =
  var cp: ChunkBlockPos
  construct(cp, pos)
  let r = random.genrand_int32()
  let bedrock = blk(Block.mBedrock).blockId.value
  let arr = cast[ptr UncheckedArray[uint8]](blocks.blocks)
  let base = (int(cp.z) + int(cp.x) * int(blocks.depth)) * int(blocks.height)
  for i in 0 ..< int(r and 3) + 2:
    arr[base + i] = bedrock

proc getGrassColor(self: Biome, pos: BlockPos): int32 {.impl: "biome_getGrassColor".} =
  FoliageColor.getGrassColor(clamp01(self.getTemperature()), clampDownfall(self.downfall))

proc getMapGrassColor(self: Biome, pos: BlockPos): int32 {.impl: "biome_getMapGrassColor".} =
  cast[int32](FoliageColor.getMapGrassColor(clamp01(self.getTemperature()), clampDownfall(self.downfall)))

proc refreshBiomes(T: typedesc[Biome], seed: uint32) {.impl: "biome_refreshBiomes".} =
  for i in 0 ..< 0x100:
    let b = Biome.mBiomes[i]
    if b != nil:
      b.refreshBiome(seed)

proc ResetInstanceData(T: typedesc[Biome]) {.impl: "biome_ResetInstanceData".} =
  for i in 0 ..< 0x100:
    let b = Biome.mBiomes[i]
    if b != nil:
      b.snowAccumulation = 0
      b.foliageSnow = 0

proc SaveInstanceData(T: typedesc[Biome], storage: LevelStorage) {.impl: "biome_SaveInstanceData".} =
  let list = newListTag()
  for i in 0 ..< 0x100:
    let biome = Biome.mBiomes[i]
    if biome != nil:
      let tag = newCompoundTag()
      if not (0.0'f32 >= biome.snowAccumulation):
        tag.putFloat("snowAccumulation", biome.snowAccumulation)
      if not (0.0'f32 >= biome.foliageSnow):
        tag.putFloat("foliageSnow", biome.foliageSnow)
      if not tag.isEmpty():
        tag.putByte("id", cast[uint8](biome.id and 0xff))
        list.add(tag)
  if 0 < list.size():
    let root = newCompoundTag("root")
    root.put("list", list)
    storage.saveData("BiomeData", root)

proc LoadInstanceData(T: typedesc[Biome], storage: LevelStorage) {.impl: "biome_LoadInstanceData".} =
  var stored = storage.loadData("BiomeData")
  if stored.len != 0:
    let input = StringByteInput(idx: 0, size: int32(stored.len), buffer: addr stored)
    let root = NbtIo.read(input)
    let list = root.getList("list")
    if list != nil:
      var i = 0'i32
      while i < list.size():
        let entry = list.get(i)
        if ord(entry.getId()) == 10:
          let tag = CompoundTag(entry)
          let biome = Biome.mBiomes[int(tag.getByte("id"))]
          if biome != nil:
            biome.snowAccumulation = tag.getFloat("snowAccumulation")
            biome.foliageSnow = tag.getFloat("foliageSnow")
        i = i + 1

proc createMutatedCopy(self: Biome, id: int32): Biome {.impl: "biome_createMutatedCopyV2".} =
  newMutatedBiome(id, self)

proc getBiomeType(self: Biome): BiomeBiomeType {.impl: "biome_getBiomeType".} =
  self.biomeType

proc getTemperatureCategory(self: Biome): int32 {.impl: "biome_getTemperatureCategory".} =
  if self.temperature < 0.2'f32: 1
  elif self.temperature < 1.0'f32: 2
  else: 3

proc isSame(self: Biome, other: Biome): bool {.impl: "biome_isSame".} =
  if other == self: return true
  if other == nil: return false
  self.biomeType.int32 == other.biomeType.int32

proc getDownfallInt(self: Biome): int32 {.impl: "biome_getDownfallInt".} =
  ftoi(self.downfall * 65536.0'f32)

proc isSnowCovered(self: Biome): bool {.impl: "biome_isSnowCovered".} =
  not (self.snowAccumulation <= 0)

proc isHumid(self: Biome): bool {.impl: "biome_isHumid".} =
  not (self.downfall <= 0.85'f32)

proc getTemperature(self: Biome): float32 {.impl: "biome_getTemperature".} =
  self.temperature

proc refreshBiome(self: Biome, seed: uint32) {.impl: "biome_refreshBiome".} =
  discard

proc destruct(self: Biome) {.impl: "biome_destruct".} =
  discard
