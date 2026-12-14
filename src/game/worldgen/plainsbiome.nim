import api

template blk(x: untyped): Block = x

proc construct(self: PlainsBiome, id: int32) {.impl: "plainsbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(11), nil)
  self.sunflowers = false
  self.setTemperatureAndDownfall(0.8, 0.4)
  self.setDepthAndScale(Biome.HEIGHTS_LOWLANDS)
  self.creatures.add initMobSpawnerData(EntityType(0x205317), 4, 2, 6,
    proc (mobs: var seq[Mob], r: var Random) {.closure, raises: [].} = MobSpawnUtils.spawnHorseHerd(mobs, r), nil, false)
  self.creatures.add initMobSpawnerData(EntityType(0x205318), 1, 2, 6, nil, nil, false)
  self.decorator.treeCount = 0.05000000074505806
  self.decorator.flowerCount = 4
  self.decorator.grassCount = 10

proc getRandomFlowerTypeAndData(self: PlainsBiome, random: var Random, pos: BlockPos): FullBlock {.impl: "plainsbiome_getRandomFlowerTypeAndData".} =
  let n = self.surfaceNoise[].getValue(float32(pos.x) * 0.004999999888241291'f32, float32(pos.z) * 0.004999999888241291'f32)
  let r = random.genrand_int32()
  if not (float64(n) >= -0.8):
    return FullBlock(id: blk(Block.mRedFlower).blockId, data: (uint8(r and 0xff) and 3) or 4)
  if r mod 3 == 0:
    return FullBlock(id: blk(Block.mYellowFlower).blockId, data: 0)
  let r2 = random.genrand_int32()
  result.id = blk(Block.mRedFlower).blockId
  if r2 mod 3 == 1:
    result.data = 3
  elif r2 mod 3 != 0:
    result.data = 8
  else:
    result.data = 0

proc placeDoublePlants(self: PlainsBiome, region: BlockSource, random: var Random, origin: BlockPos, count: int, plantType: int32) =
  for i in 0 ..< count:
    let r1 = random.genrand_int32()
    let r2 = random.genrand_int32()
    var p = BlockPos(x: int32(r1 and 0xf) + origin.x, y: origin.y, z: int32(r2 and 0xf) + origin.z)
    let h = cast[uint32](int32(cast[int16](region.getHeightmap(p.x, p.z))) + 0x20)
    var y = 0'u32
    if h != 0:
      y = random.genrand_int32() mod h
    p.y = cast[int32](y)
    discard DoublePlantFeature(self.decorator.unk80).place(region, p, random, plantType)

proc decorate(self: PlainsBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "plainsbiome_decorate".} =
  let n = self.surfaceNoise[].getValue(float32(origin.x + 8) * 0.004999999888241291'f32,
    float32(origin.z + 8) * 0.004999999888241291'f32)
  if -0.8 <= float64(n):
    if not legacy:
      self.decorator.flowerCount = 4
      self.decorator.grassCount = 10
      placeDoublePlants(self, region, random, origin, 7, 2)
  else:
    self.decorator.flowerCount = 15
    self.decorator.grassCount = 5
  if self.sunflowers:
    placeDoublePlants(self, region, random, origin, 10, 0)
  Biome_decorate(self, region, random, origin, legacy, depthScale)

proc createMutatedCopy(self: PlainsBiome, id: int32): Biome {.impl: "plainsbiome_createMutatedCopy".} =
  let b = newPlainsBiome(id)
  discard b.setName("Sunflower Plains")
  b.sunflowers = true
  b.setColor(0x8db360)
  b.oddColor = 0xd9cb4a
  b

proc getTreeFeature(self: PlainsBiome, random: ptr Random): Feature {.impl: "plainsbiome_getTreeFeature".} =
  let r = random[].genrand_int32()
  if r mod 3 == 0:
    return self.decorator.fancyTreeFeature
  self.decorator.oakFeature

proc destruct(self: PlainsBiome) {.impl: "plainsbiome_destruct".} =
  discard
