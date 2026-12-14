import api

template blk(x: untyped): Block = x

proc construct(self: BeachBiome, id: int32) {.impl: "beachbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(0), nil)
  self.creatures.setLen(0)
  self.topBlock.id = blk(Block.mSand).blockId
  self.fillerBlock.id = blk(Block.mSand).blockId
  let d = self.decorator
  d.treeCount = -999.0
  d.deadBushCount = 0
  d.reedsCount = 0
  d.cactusCount = 0

proc destruct(self: BeachBiome) {.impl: "beachbiome_destruct".} =
  discard
