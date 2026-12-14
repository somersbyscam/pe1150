import api
import game/worldgen/worldgentypes

proc place(self: WaterlilyFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "waterlilyfeature_place".} =
  for i in 0 ..< 10:
    let p = scatter8(random, pos)
    if region.isEmptyBlock(p) and Block.mWaterlily.mayPlace(region, p):
      discard self.setBlockAndData(region, p, FullBlock(id: Block.mWaterlily.blockId, data: 0))
  true

proc destruct(self: WaterlilyFeature) {.impl: "waterlilyfeature_destruct".} =
  discard
