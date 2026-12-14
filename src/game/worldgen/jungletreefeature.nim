import api
import game/worldgen/worldgentypes

proc construct(self: JungleTreeFeature, placer: Entity) {.impl: "jungletreefeature_construct".} =
  construct(TreeFeature(self), placer, 3, 3, true)

proc place(self: JungleTreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "jungletreefeature_place".} =
  let r = random.genrand_int32()
  self.place(region, pos, random, cast[int32](r mod 7 + 4))

proc destruct(self: JungleTreeFeature) {.impl: "jungletreefeature_destruct".} =
  discard
