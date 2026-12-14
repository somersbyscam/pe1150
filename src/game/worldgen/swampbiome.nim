import api

template blk(x: untyped): Block = x

proc construct(self: SwampBiome, id: int32) {.impl: "swampbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(15), nil)
  let d = self.decorator
  d.treeCount = 2.0
  d.reedsCount = 10
  d.clayCount = 1
  d.waterlilyCount = 4
  d.sandCount = 0
  d.gravelCount = 0
  d.flowerCount = 1
  d.grassCount = 5
  d.deadBushCount = 1
  d.mushroomCount = 8
  self.waterColor = Color(r: 0.7843137979507446, g: 0.686274528503418, b: 0.29411765933036804, a: 0.800000011920929)
  self.underwaterColor = Color(r: 0.11372549831867218, g: 0.11372549831867218, b: 0.12941177189350128, a: 0.75)
  self.monsters.add initMobSpawnerData(EntityType(0xb25), 1, 1, 1, nil, nil, false)

proc getTreeFeature(self: SwampBiome, random: ptr Random): Feature {.impl: "swampbiome_getTreeFeature".} =
  if random[].genrand_int32() mod 20 == 0:
    return self.decorator.hugeMushroomFeature
  self.decorator.swampTreeFeature

proc getGrassColor(self: SwampBiome, pos: BlockPos): int32 {.impl: "swampbiome_getGrassColor".} =
  let n = self.surfaceNoise[].getValue(float32(pos.x) * 0.02250000089406967'f32, float32(pos.z) * 0.02250000089406967'f32)
  FoliageColor.getSwampGrassColor(n + 0.6000000238418579'f32)

proc getMapGrassColor(self: SwampBiome, pos: BlockPos): int32 {.impl: "swampbiome_getMapGrassColor".} =
  let n = self.surfaceNoise[].getValue(float32(pos.x) * 0.02250000089406967'f32, float32(pos.z) * 0.02250000089406967'f32)
  if not (n >= -0.10000000149011612'f32): 0x4c763c else: 0x6a7039

proc getFoliageColor(self: SwampBiome): int32 {.impl: "swampbiome_getFoliageColor".} =
  let t = self.getTemperature()
  let over = 1.0'f32 < t
  var tc = t
  tc = maxss(tc, 0.0'f32)
  if over: tc = 1.0'f32
  let d = self.getDownfall()
  var dc = 0.0'f32
  dc = maxss(0.0'f32, d)
  if 1.0'f32 < d: dc = 1.0'f32
  FoliageColor.getSwampFoliageColor(tc, dc)

proc getMapFoliageColor(self: SwampBiome): int32 {.impl: "swampbiome_getMapFoliageColor".} =
  0x6a7039

proc getRandomFlowerTypeAndData(self: SwampBiome, random: var Random, pos: BlockPos): FullBlock {.impl: "swampbiome_getRandomFlowerTypeAndData".} =
  FullBlock(id: blk(Block.mRedFlower).blockId, data: 1)

proc decorate(self: SwampBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "swampbiome_decorate".} =
  Biome_decorate(self, region, random, origin, legacy, depthScale)
  if (random.genrand_int32() and 0x3f) == 0:
    discard self.decorator.unk6c.place(region, origin, random)

proc buildSurfaceAt(self: SwampBiome, random: var Random, blocks: var BlockVolume, pos: BlockPos, noise: float32, seaLevel: int16) {.impl: "swampbiome_buildSurfaceAt".} =
  let n = self.surfaceNoise[].getValue(float32(pos.x) * 0.25'f32, float32(pos.z) * 0.25'f32)
  if 0.0'f32 < n:
    var cp: ChunkBlockPos
    construct(cp, pos)
    let arr = cast[ptr UncheckedArray[uint8]](blocks.blocks)
    let col = (int(cp.z) + int(cp.x) * int(blocks.depth)) * int(blocks.height)
    var y = 0x7f
    while true:
      let id = arr[col + y]
      let b = Block.mBlocks[id]
      if b.getMaterial().isType(MaterialType(0)):
        let water = blk(Block.mStillWater).blockId.value
        if y == 0x3e and id != water:
          arr[col + y] = water
          if not (n >= 0.11999999731779099'f32):
            arr[col + y + 1] = blk(Block.mWaterlily).blockId.value
        break
      dec y
      if y == -1: break
  self.buildSurfaceAtDefault(random, blocks, pos, noise, seaLevel)

proc destruct(self: SwampBiome) {.impl: "swampbiome_destruct".} =
  discard
