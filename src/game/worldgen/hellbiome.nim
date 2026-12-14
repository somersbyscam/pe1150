import api

proc construct(self: HellBiome, id: int32) {.impl: "hellbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(5), nil)
  self.monsters.setLen(0)
  self.creatures.setLen(0)
  self.waterCreatures.setLen(0)
  self.ambientCreatures.setLen(0)
  self.monsters.add initMobSpawnerData(EntityType(0xb29), 50, 4, 4, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0x10b24), 100, 4, 4, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0xb2a), 10, 1, 4, nil, nil, false)
  self.monsters.add initMobSpawnerData(EntityType(0xb26), 6, 1, 1, nil, nil, false)

proc getCreatureProbability(self: HellBiome): float32 {.impl: "hellbiome_getCreatureProbability".} =
  0.3

proc destruct(self: HellBiome) {.impl: "hellbiome_destruct".} =
  discard
