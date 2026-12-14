import api
import game/worldgen/worldgentypes

proc construct(self: BirchFeature, placer: Entity, superBirch: bool) {.impl: "birchfeature_construct".} =
  construct(TreeFeature(self), placer, 2, 2, false)
  self.superBirch = superBirch

proc place(self: BirchFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "birchfeature_place".} =
  var h = cast[int32](random.genrand_int32() mod 3 + 5)
  if self.superBirch:
    h = h + cast[int32](random.genrand_int32() mod 7)
  self.place(region, pos, random, h)

proc destruct(self: BirchFeature) {.impl: "birchfeature_destruct".} =
  discard
