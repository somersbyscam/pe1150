import api, structurestypes

proc construct(self: EndCityFeature, levelSource: TheEndRandomLevelSource) {.impl: "endcityfeature_construct".} =
  construct(LargeFeature(self))
  self.levelSource = levelSource
  EndCityPieces.init()

proc getNearestGeneratedFeature(self: EndCityFeature, region: BlockSource, origin: BlockPos, outPos: var BlockPos): bool {.impl: "endcityfeature_getNearestGeneratedFeature".} =
  StructureFeature.findNearestFeaturePositionBySpacing(region, self, origin, outPos, 0x14, 0xb, 0x9e7f71, true, 100, false)

proc isFeatureChunk(self: EndCityFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "endcityfeature_isFeatureChunk".} =
  var ax = chunkPos.x
  if ax < 0:
    ax = ax - 0x13
  var az = chunkPos.z
  if az < 0:
    az = az - 0x13
  StructureFeature.setRandomSeedFor(random, ax div 0x14, az div 0x14, 0x9e7f71, biomeSource)
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  let fx = int32(((r2 mod 9'u32) + (r1 mod 9'u32)) shr 1) +% (ax div 0x14) *% 0x14
  let r3 = random.genrand_int32()
  let r4 = random.genrand_int32()
  if chunkPos.x != fx:
    return false
  if chunkPos.z != int32(((r3 mod 9'u32) + (r4 mod 9'u32)) shr 1) +% (az div 0x14) *% 0x14:
    return false
  if not self.levelSource.isIslandChunk(fx, chunkPos.z):
    return false
  let y = EndCityStart.getYPositionForFeature(chunkPos, self.levelSource.getDimension(), self.levelSource)
  y > 0x3b

proc createStructureStart(self: EndCityFeature, dimension: Dimension, random: var Random, chunkPos: ChunkPos): StructureStart {.impl: "endcityfeature_createStructureStart".} =
  newEndCityStart(dimension, self.levelSource, random, chunkPos)

proc destruct(self: EndCityFeature) {.impl: "endcityfeature_destruct".} =
  discard

proc getFeatureName(self: EndCityFeature): string {.impl: "endcityfeature_getFeatureName".} =
  "EndCity"
