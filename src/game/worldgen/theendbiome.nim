import api

template blk(x: untyped): Block = x

proc construct(self: TheEndBiome, id: int32) {.impl: "theendbiome_construct".} =
  let d = TheEndBiomeDecorator()
  construct(BiomeDecorator(d))
  construct(Biome(self), id, BiomeBiomeType(17), d)
  self.monsters.setLen(0)
  self.creatures.setLen(0)
  self.waterCreatures.setLen(0)
  self.ambientCreatures.setLen(0)
  self.monsters.add initMobSpawnerData(EntityType(0xb26), 10, 4, 4, nil, nil, false)
  self.topBlock.id = blk(Block.mDirt).blockId
  self.fillerBlock.id = blk(Block.mDirt).blockId

proc getSkyColor(self: TheEndBiome, temperature: float32): Color {.impl: "theendbiome_getSkyColor".} =
  Color.BLACK

proc destruct(self: TheEndBiome) {.impl: "theendbiome_destruct".} =
  discard
