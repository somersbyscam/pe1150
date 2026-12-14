import api

template blk(x: untyped): Block = x

proc construct(self: DesertBiome, id: int32) {.impl: "desertbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(1), nil)
  self.creatures.setLen(0)
  self.creatures.add MobSpawnerData(weight: 4,
    identifier: initEntityDefinitionIdentifier("minecraft", GlobalScope.entityTypeToString(EntityType(0x1312), EntityTypeNamespaceRules(0)), "in_desert"),
    entityType: EntityType(0x1312), minCount: 2, maxCount: 3, unk1c: false)
  self.monsters.add initMobSpawnerData(EntityType(0x30b2f), 240, 2, 4, nil, nil, false)
  self.topBlock = FullBlock(id: blk(Block.mSand).blockId, data: 0)
  self.fillerBlock.id = blk(Block.mSand).blockId
  self.decorator.treeCount = -999.0
  self.decorator.deadBushCount = 2
  self.decorator.reedsCount = 50
  self.decorator.cactusCount = 10

proc decorate(self: DesertBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "desertbiome_decorate".} =
  Biome_decorate(self, region, random, origin, legacy, depthScale)
  if random.genrand_int32() mod 500 == 0:
    let zr = int32(random.genrand_int32() and 0xf)
    let xr = int32(random.genrand_int32() and 0xf)
    discard region.getHeightmap(BlockPos(x: xr, y: 0, z: zr))
    discard self.decorator.unk68.place(region, BlockPos(x: origin.x + xr, y: origin.y + 0x80, z: origin.z + zr), random)
  if (random.genrand_int32() and 0x3f) == 0:
    discard self.decorator.unk6c.place(region, origin, random)

proc destruct(self: DesertBiome) {.impl: "desertbiome_destruct".} =
  discard
