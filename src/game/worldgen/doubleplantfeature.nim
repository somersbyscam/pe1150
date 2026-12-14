import api
import game/worldgen/worldgentypes

proc place(self: DoublePlantFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "doubleplantfeature_place".} =
  self.place(region, pos, random, 2)

proc place(self: DoublePlantFeature, region: BlockSource, pos: BlockPos, random: var Random, plantType: int32): bool {.impl: "doubleplantfeature_placeV2".} =
  for i in 0 ..< 0x40:
    let p = scatter8(random, pos)
    if region.isEmptyBlock(p) and p.y < int32(region.maxHeight) - 2 and Block.mDoublePlant.mayPlace(region, p):
      DoublePlantBlock(Block.mDoublePlant).placeAt(region, p, cast[uint8](plantType), 2, nil)
      result = true

proc destruct(self: DoublePlantFeature) {.impl: "doubleplantfeature_destruct".} =
  discard
