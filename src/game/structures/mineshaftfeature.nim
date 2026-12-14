import api, structurestypes

proc isFeatureChunk(self: MineshaftFeature, biomeSource: BiomeSource, random: var Random, chunkPos: ChunkPos): bool {.impl: "mineshaftfeature_isFeatureChunk".} =
  random.setSeed(cast[uint32](chunkPos.z xor chunkPos.x) xor biomeSource.seed)
  discard random.genrand_int32()
  let chance = random.nextFloat()
  let r = random.genrand_int32()
  if chance >= 0.004000000189989805'f32:
    return false
  let m = max(abs(chunkPos.x), abs(chunkPos.z))
  int32(r mod 80'u32) < m

proc createStructureStart(self: MineshaftFeature, dimension: Dimension, random: var Random, chunkPos: ChunkPos): StructureStart {.impl: "mineshaftfeature_createStructureStart".} =
  newMineshaftStart(dimension, random, chunkPos)

proc destruct(self: MineshaftFeature) {.impl: "mineshaftfeature_destruct".} =
  StructureFeature_destruct(self)

proc getFeatureName(self: MineshaftFeature): string {.impl: "mineshaftfeature_getFeatureName".} =
  "Mineshaft"
