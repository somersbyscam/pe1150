import api

template blk(x: untyped): Block = x

proc construct(self: IceBiome, id: int32, spikes: bool) {.impl: "icebiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(6), nil)
  self.spikes = spikes
  if spikes:
    self.topBlock.id = blk(Block.mSnow).blockId
  else:
    self.decorator.treeCount = 0.009999999776482582
  self.creatures.setLen(0)
  for i in 0 ..< self.monsters.len:
    if self.monsters[i].entityType.int32 == 0x110b22:
      self.monsters.delete(i)
      break
  self.monsters.add MobSpawnerData(weight: 120,
    identifier: initEntityDefinitionIdentifier("minecraft", GlobalScope.entityTypeToString(EntityType(0x110b2e), EntityTypeNamespaceRules(0)), "change_to_skeleton"),
    entityType: EntityType(0x110b2e), minCount: 1, maxCount: 2, unk1c: false)
  self.creatures.add initMobSpawnerData(EntityType(0x131c), 1, 1, 2,
    proc (mobs: var seq[Mob], r: var Random) {.closure, raises: [].} = MobSpawnUtils.spawnPolarBearHerd(mobs, r), nil, false)
  self.creatures.add MobSpawnerData(weight: 4,
    identifier: initEntityDefinitionIdentifier("minecraft", "rabbit", "in_snow"),
    entityType: EntityType(0x1312), minCount: 1, maxCount: 2, unk1c: false)

proc getCreatureProbability(self: IceBiome): float32 {.impl: "icebiome_getCreatureProbability".} =
  Biome_getCreatureProbability(self)

proc placeAtHeight(region: BlockSource, random: var Random, origin: BlockPos, f: Feature) =
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  var p = BlockPos(x: int32(r1 and 0xf) + origin.x, y: 0, z: int32(r2 and 0xf) + origin.z)
  p.y = int32(region.getHeightmap(p))
  discard f.place(region, p, random)

proc decorate(self: IceBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "icebiome_decorate".} =
  if self.spikes:
    for i in 0 ..< 3:
      placeAtHeight(region, random, origin, self.decorator.unka4)
    for i in 0 ..< 2:
      placeAtHeight(region, random, origin, self.decorator.icePatchFeature)
  Biome_decorate(self, region, random, origin, legacy, depthScale)

proc getTreeFeature(self: IceBiome, random: ptr Random): Feature {.impl: "icebiome_getTreeFeature".} =
  self.decorator.spruceFeature

proc createMutatedCopy(self: IceBiome, id: int32): Biome {.impl: "icebiome_createMutatedCopy".} =
  let b = newIceBiome(id, true)
  b.setColor(0xd2ffff, true)
  discard b.setName(self.name & " Spikes")
  discard b.setSnowAccumulation(0.5, 1.5)
  b.setTemperatureAndDownfall(0.0, 1.0)
  b.setDepthAndScale(BiomeBiomeHeight(depth: self.depth + 0.10000000149011612'f32, scale: 0.10000000149011612'f32 + self.scale))
  b.depth = self.depth + 0.30000001192092896'f32
  b.scale = self.scale + 0.4000000059604645'f32
  b

proc destruct(self: IceBiome) {.impl: "icebiome_destruct".} =
  discard
