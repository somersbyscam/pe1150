import api

template blk(x: untyped): Block = x

proc construct(self: MushroomIslandBiome, id: int32) {.impl: "mushroomislandbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(9), nil)
  let d = self.decorator
  d.treeCount = -100.0
  d.flowerCount = -100
  d.grassCount = -100
  d.mushroomCount = 1
  d.hugeMushroomCount = 1
  self.topBlock.id = blk(Block.mMycelium).blockId
  self.monsters.setLen(0)
  self.creatures.setLen(0)
  self.waterCreatures.setLen(0)
  self.creatures.add initMobSpawnerData(EntityType(0x1310), 8, 4, 8, nil, nil, false)

proc destruct(self: MushroomIslandBiome) {.impl: "mushroomislandbiome_destruct".} =
  discard
