import api

proc construct(self: MutatedBiome, id: int32, base: Biome) {.impl: "mutatedbiome_construct".} =
  construct(Biome(self), id, base.biomeType, nil)
  self.base = base
  Biome_setColor(self, base.color, true)
  self.name = base.name & " M"
  self.topBlock.id = base.topBlock.id
  self.fillerBlock.id = base.fillerBlock.id
  self.leafColor = base.leafColor
  self.waterColor = base.waterColor
  self.snowAccumulation = base.snowAccumulation
  self.rain = base.rain
  self.creatures = base.creatures
  self.monsters = base.monsters
  self.waterCreatures = base.waterCreatures
  self.temperature = base.temperature
  self.downfall = base.downfall
  self.depth = base.depth + 0.1'f32
  self.scale = base.scale + 0.2'f32

proc decorate(self: MutatedBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "mutatedbiome_decorate".} =
  self.base.decorate(region, random, origin, legacy, depthScale)

proc buildSurfaceAt(self: MutatedBiome, random: var Random, blocks: var BlockVolume, pos: BlockPos, noise: float32, seaLevel: int16) {.impl: "mutatedbiome_buildSurfaceAt".} =
  self.base.buildSurfaceAt(random, blocks, pos, noise, seaLevel)

proc getCreatureProbability(self: MutatedBiome): float32 {.impl: "mutatedbiome_getCreatureProbability".} =
  self.base.getCreatureProbability()

proc getTreeFeature(self: MutatedBiome, random: ptr Random): Feature {.impl: "mutatedbiome_getTreeFeature".} =
  self.base.getTreeFeature(random)

proc getFoliageColor(self: MutatedBiome): int32 {.impl: "mutatedbiome_getFoliageColor".} =
  self.base.getFoliageColor()

proc getMapFoliageColor(self: MutatedBiome): int32 {.impl: "mutatedbiome_getMapFoliageColor".} =
  self.base.getMapFoliageColor()

proc getGrassColor(self: MutatedBiome, pos: BlockPos): int32 {.impl: "mutatedbiome_getGrassColor".} =
  self.base.getGrassColor(pos)

proc getMapGrassColor(self: MutatedBiome, pos: BlockPos): int32 {.impl: "mutatedbiome_getMapGrassColor".} =
  self.base.getMapGrassColor(pos)

proc isSame(self: MutatedBiome, other: Biome): bool {.impl: "mutatedbiome_isSame".} =
  self.base.isSame(other)

proc getTemperatureCategory(self: MutatedBiome): int32 {.impl: "mutatedbiome_getTemperatureCategory".} =
  self.base.getTemperatureCategory()

proc destruct(self: MutatedBiome) {.impl: "mutatedbiome_destruct".} =
  Biome_destruct(self)
