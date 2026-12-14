import api

proc construct(self: OceanBiome, id: int32) {.impl: "oceanbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(10), nil)
  self.creatures.setLen(0)
  self.waterCreatures.add initMobSpawnerData(EntityType(0x2311), 10, 1, 2, nil, nil, false)

proc destruct(self: OceanBiome) {.impl: "oceanbiome_destruct".} =
  discard

proc getCreatureProbability(self: OceanBiome): float32 {.impl: "oceanbiome_getCreatureProbability".} =
  0.1

proc getTemperatureCategory(self: OceanBiome): int32 {.impl: "oceanbiome_getTemperatureCategory".} =
  0
