import api

proc construct(self: FixedBiomeSource, seed: uint32, biomeId: int32) {.impl: "fixedbiomesource_construct".} =
  construct(BiomeSource(self), seed)
  self.biomeId = biomeId

proc fillBiomeData(self: FixedBiomeSource, chunk: LevelChunk, x: int32, z: int32) {.impl: "fixedbiomesource_fillBiomeData".} =
  for zz in 0'u8 ..< 16'u8:
    for xx in 0'u8 ..< 16'u8:
      chunk.setBiome(Biome.getBiome(self.biomeId), ChunkBlockPos(x: xx, z: zz, y: 0))

proc getBiome(self: FixedBiomeSource, x: int32, z: int32): Biome {.impl: "fixedbiomesource_getBiome".} =
  Biome.getBiome(self.biomeId)

proc getBiome(self: FixedBiomeSource, pos: BlockPos): Biome {.impl: "fixedbiomesource_getBiomeV2".} =
  Biome.getBiome(self.biomeId)

proc getBiomeArea(self: FixedBiomeSource, box: BoundingBox, scale: uint32): BiomeSourceBiomeArea {.impl: "fixedbiomesource_getBiomeArea".} =
  initBiomeSourceBiomeArea(box, scale, Biome.getBiome(self.biomeId))

proc destruct(self: FixedBiomeSource) {.impl: "fixedbiomesource_destruct".} =
  discard

proc fillRawBiomeData(self: FixedBiomeSource, biomes: ptr Biome, x: int32, z: int32) {.impl: "fixedbiomesource_fillRawBiomeData".} =
  discard

proc getSpawnPosition(self: FixedBiomeSource): BlockPos {.impl: "fixedbiomesource_getSpawnPosition".} =
  discard

proc findValidSpawnPosition(self: FixedBiomeSource, data: var LayerData, x: int32, z: int32, outPos: var BlockPos): bool {.impl: "fixedbiomesource_findValidSpawnPosition".} =
  false

proc isValidSpawn(self: FixedBiomeSource, id: int32): bool {.impl: "fixedbiomesource_isValidSpawn".} =
  false

proc containsOnly(self: FixedBiomeSource, x: int32, z: int32, radius: int32, allowed: seq[int32]): bool {.impl: "fixedbiomesource_containsOnly".} =
  false
