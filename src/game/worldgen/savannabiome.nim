import api

proc construct(self: SavannaBiome, id: int32) {.impl: "savannabiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(13), nil)
  self.creatures.add initMobSpawnerData(EntityType(0x205317), 1, 2, 6,
    proc (mobs: var seq[Mob], r: var Random) {.closure, raises: [].} = MobSpawnUtils.spawnHorseHerd(mobs, r), nil, false)
  self.creatures.add initMobSpawnerData(EntityType(0x131d), 8, 4, 4, nil, nil, false)
  let d = self.decorator
  d.treeCount = 1.0
  d.flowerCount = 4
  d.grassCount = 20

proc getTreeFeature(self: SavannaBiome, random: ptr Random): Feature {.impl: "savannabiome_getTreeFeature".} =
  if random[].genrand_int32() mod 5 != 0:
    return self.decorator.savannaTreeFeature
  self.decorator.oakFeature

proc decorate(self: SavannaBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "savannabiome_decorate".} =
  if not legacy:
    let r1 = random.genrand_int32()
    let r2 = random.genrand_int32()
    var p = BlockPos(x: int32(r1 and 0xf) + origin.x, y: 0, z: int32(r2 and 0xf) + origin.z)
    p.y = int32(cast[int16](region.getHeightmap(p.x, p.z)))
    discard DoublePlantFeature(self.decorator.unk80).place(region, p, random, 2)
  Biome_decorate(self, region, random, origin, legacy, depthScale)

proc createMutatedCopy(self: SavannaBiome, id: int32): Biome {.impl: "savannabiome_createMutatedCopy".} =
  let b = newMutatedSavannaBiome(id, self)
  b.temperature = (self.temperature + 1.0'f32) * 0.5'f32
  b.depth = self.depth * 0.5'f32 + 0.3'f32
  b.scale = 0.5'f32 * self.scale + 1.2'f32
  b

proc destruct(self: SavannaBiome) {.impl: "savannabiome_destruct".} =
  discard
