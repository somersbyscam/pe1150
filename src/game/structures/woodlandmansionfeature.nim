import api, structurestypes

proc construct(self: WoodlandMansionFeature, levelSource: RandomLevelSource) {.impl: "woodlandmansionfeature_construct".} =
  construct(LargeFeature(self))
  self.spacing = 0x50
  self.separation = 0x14
  self.levelSource = levelSource
  self.allowedBiomes.add(biomeId(roofedForest))
  self.allowedBiomes.add(biomeId(roofedForestMutated))

proc getFeatureName(self: WoodlandMansionFeature): string {.impl: "woodlandmansionfeature_getFeatureName".} =
  "Mansion"

proc getNearestGeneratedFeature(self: WoodlandMansionFeature, region: BlockSource, origin: BlockPos, outPos: var BlockPos): bool {.impl: "woodlandmansionfeature_getNearestGeneratedFeature".} =
  StructureFeature.findNearestFeaturePositionBySpacing(region, self, origin, outPos, self.spacing, self.separation, 0x9e7f77, true, 100, false)

proc isFeatureChunk(self: WoodlandMansionFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "woodlandmansionfeature_isFeatureChunk".} =
  var fx, fz: int32
  gridChunk(chunkPos, self.spacing, self.separation, random, biomeSource, 0x9e7f77, fx, fz)
  if chunkPos.x == fx and chunkPos.z == fz:
    return biomeSource.containsOnly((fx shl 4) or 8, (fz shl 4) or 8, 0x20, self.allowedBiomes)
  false

proc createStructureStart(self: WoodlandMansionFeature, dimension: Dimension, random: var Random, chunkPos: ChunkPos): StructureStart {.impl: "woodlandmansionfeature_createStructureStart".} =
  newWoodlandMansionStart(dimension, self.levelSource, random, chunkPos.x, chunkPos.z)

proc destruct(self: WoodlandMansionFeature) {.impl: "woodlandmansionfeature_destruct".} =
  discard
