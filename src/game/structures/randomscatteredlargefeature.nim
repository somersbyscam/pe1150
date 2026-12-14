import api, structurestypes

proc destruct(self: RandomScatteredLargeFeature) {.impl: "randomscatteredlargefeature_destruct".} =
  discard

proc construct(self: RandomScatteredLargeFeature) {.impl: "randomscatteredlargefeature_construct".} =
  construct(LargeFeature(self))
  self.spacing = 32
  self.minSeparation = 8
  self.allowedBiomes.add(biomeId(desert))
  self.allowedBiomes.add(biomeId(desertHills))
  self.allowedBiomes.add(biomeId(jungle))
  self.allowedBiomes.add(biomeId(jungleHills))
  self.allowedBiomes.add(biomeId(swampland))
  self.allowedBiomes.add(biomeId(swamplandMutated))
  self.allowedBiomes.add(biomeId(iceFlats))
  self.allowedBiomes.add(biomeId(taigaCold))
  var witch: MobSpawnerData
  construct(witch, EntityType(0xb2d), 1, 1, 1, nil, nil, true)
  self.swampHutEnemies.add(witch)

proc getFeatureName(self: RandomScatteredLargeFeature): string {.impl: "randomscatteredlargefeature_getFeatureName".} =
  "Temple"

proc getNearestGeneratedFeature(self: RandomScatteredLargeFeature, region: BlockSource, origin: BlockPos, outPos: var BlockPos): bool {.impl: "randomscatteredlargefeature_getNearestGeneratedFeature".} =
  StructureFeature.findNearestFeaturePositionBySpacing(region, self, origin, outPos, self.spacing, self.minSeparation, 0xdb1471, false, 100, false)

proc isFeatureChunk(self: RandomScatteredLargeFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "randomscatteredlargefeature_isFeatureChunk".} =
  let x = chunkPos.x
  let z = chunkPos.z
  var ax = x
  if x < 0:
    ax = (x + 1) - self.spacing
  var az = z
  if z < 0:
    az = (z + 1) - self.spacing
  let spacing = self.spacing
  let gx = ax div spacing
  let gz = az div spacing
  StructureFeature.setRandomSeedFor(random, gx, gz, 0xdb1471, biomeSource)
  let sp = self.spacing
  var fx = gx *% sp
  var rz = 0'i32
  if sp - self.minSeparation != 0:
    fx = fx +% cast[int32](random.genrand_int32() mod cast[uint32](sp - self.minSeparation))
    rz = random.nextInt(self.spacing - self.minSeparation)
  if x == fx and z == rz +% sp *% gz:
    let biome = biomeSource.getBiome(BlockPos(x: (x shl 4) or 8, y: 0, z: (z shl 4) or 8))
    if biome != nil:
      for id in self.allowedBiomes:
        if biome.id == id:
          return true
  false

proc createStructureStart(self: RandomScatteredLargeFeature, dimension: Dimension, random: var Random, chunkPos: ChunkPos): StructureStart {.impl: "randomscatteredlargefeature_createStructureStart".} =
  newScatteredFeatureStart(dimension, random, chunkPos.x, chunkPos.z)

proc getEnemiesAt(self: RandomScatteredLargeFeature, pos: BlockPos): ptr seq[MobSpawnerData] {.impl: "randomscatteredlargefeature_getEnemiesAt".} =
  let start = self.getStructureAt(pos.x, pos.y, pos.z)
  if start != nil:
    for piece in start.pieces:
      if piece.getType() == sptSwamplandHut:
        return addr self.swampHutEnemies
  addr self.enemies
