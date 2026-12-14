import api

template blk(x: untyped): Block = x

proc construct(self: StoneBeachBiome, id: int32) {.impl: "stonebeachbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(14), nil)
  self.creatures.setLen(0)
  self.topBlock.id = blk(Block.mStone).blockId
  self.fillerBlock.id = blk(Block.mStone).blockId
  let d = self.decorator
  d.treeCount = -999.0
  d.deadBushCount = 0
  d.reedsCount = 0
  d.cactusCount = 0

proc destruct(self: StoneBeachBiome) {.impl: "stonebeachbiome_destruct".} =
  discard
