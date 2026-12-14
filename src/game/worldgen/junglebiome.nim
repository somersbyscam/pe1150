import api

proc construct(self: JungleBiome, id: int32, isEdge: bool) {.impl: "junglebiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(7), nil)
  self.isEdge = isEdge
  let d = self.decorator
  d.treeCount = if isEdge: 2.0'f32 else: 25.0'f32
  d.grassCount = 25
  d.flowerCount = 4
  if not isEdge:
    self.creatures.add initMobSpawnerData(EntityType(0x5316), 2, 1, 1, nil, nil, false)
  self.creatures.add initMobSpawnerData(EntityType(0x130a), 10, 4, 4, nil, nil, false)

proc getTreeFeature(self: JungleBiome, random: ptr Random): Feature {.impl: "junglebiome_getTreeFeature".} =
  if random[].genrand_int32() mod 10 == 0:
    return self.decorator.fancyTreeFeature
  if (random[].genrand_int32() and 1) == 0:
    return self.decorator.groundBushFeature
  if not self.isEdge:
    if random[].genrand_int32() mod 10 == 0:
      return self.decorator.megaJungleTreeFeature
  self.decorator.jungleTreeFeature

proc getGrassFeature(self: JungleBiome, random: ptr Random): Feature {.impl: "junglebiome_getGrassFeature".} =
  if (random[].genrand_int32() and 3) == 0:
    return self.decorator.fernFeature
  self.decorator.tallGrassFeature

proc decorate(self: JungleBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "junglebiome_decorate".} =
  Biome_decorate(self, region, random, origin, legacy, depthScale)
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  var p = BlockPos(x: int32(r1 and 0xf) + origin.x, y: origin.y, z: int32(r2 and 0xf) + origin.z)
  let h = cast[int16](region.getHeightmap(p.x, p.z))
  var y = 0'u32
  if h != 0:
    y = random.genrand_int32() mod cast[uint32](int32(h) * 2)
  p.y = cast[int32](y)
  discard self.decorator.unkb8.place(region, p, random)
  for i in 0 ..< 0x32:
    let a = random.genrand_int32()
    let b = random.genrand_int32()
    let q = BlockPos(x: int32(a and 0xf) + 8 + origin.x, y: origin.y + 0x40, z: int32(b and 0xf) + 8 + origin.z)
    discard self.decorator.unkbc.place(region, q, random)

proc destruct(self: JungleBiome) {.impl: "junglebiome_destruct".} =
  discard
