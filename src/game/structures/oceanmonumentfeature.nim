import api, structurestypes

proc destruct(self: OceanMonumentFeature) {.impl: "oceanmonumentfeature_destruct".} =
  discard

proc construct(self: OceanMonumentFeature) {.impl: "oceanmonumentfeature_construct".} =
  construct(LargeFeature(self))
  self.spacing = 0x20
  self.minSeparation = 5
  self.deepBiomes.add(biomeId(deepOcean))
  self.oceanBiomes.add(biomeId(deepOcean))
  self.oceanBiomes.add(biomeId(frozenOcean))
  self.oceanBiomes.add(biomeId(frozenRiver))
  self.oceanBiomes.add(biomeId(ocean))
  self.oceanBiomes.add(biomeId(river))
  var guardian: MobSpawnerData
  construct(guardian, EntityType(0xb31), 1, 2, 4, nil, nil, false)
  self.monumentEnemies.add(guardian)

proc getFeatureName(self: OceanMonumentFeature): string {.impl: "oceanmonumentfeature_getFeatureName".} =
  "Monument"

proc getNearestGeneratedFeature(self: OceanMonumentFeature, region: BlockSource, origin: BlockPos, outPos: var BlockPos): bool {.impl: "oceanmonumentfeature_getNearestGeneratedFeature".} =
  StructureFeature.findNearestFeaturePositionBySpacing(region, self, origin, outPos, self.spacing, self.minSeparation, 0x9e7f71, true, 100, false)

proc isFeatureChunk(self: OceanMonumentFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "oceanmonumentfeature_isFeatureChunk".} =
  var fx, fz: int32
  gridChunk(chunkPos, self.spacing, self.minSeparation, random, biomeSource, 0x9e7f71, fx, fz)
  if chunkPos.x == fx and chunkPos.z == fz:
    let bx = (fx shl 4) or 8
    let bz = (chunkPos.z shl 4) or 8
    if biomeSource.containsOnly(bx, bz, 0x10, self.deepBiomes):
      if biomeSource.containsOnly(bx, bz, 0x1d, self.oceanBiomes):
        return true
  false

proc createStructureStart(self: OceanMonumentFeature, dimension: Dimension, random: var Random, chunkPos: ChunkPos): StructureStart {.impl: "oceanmonumentfeature_createStructureStart".} =
  newOceanMonumentStart(dimension, random, chunkPos.x, chunkPos.z)
