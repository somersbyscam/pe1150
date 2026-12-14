import api
import game/worldgen/worldgentypes

proc destruct(self: OakFeature) {.impl: "oakfeature_destruct".} =
  discard

proc place(self: OakFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "oakfeature_place".} =
  let r = random.genrand_int32()
  self.place(region, pos, random, cast[int32]((r mod 3) or 4))
