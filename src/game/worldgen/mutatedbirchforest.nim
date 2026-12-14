import api

proc construct(self: MutatedBirchForest, id: int32, base: Biome) {.impl: "mutatedbirchforest_construct".} =
  construct(MutatedBiome(self), id, base)

proc getTreeFeature(self: MutatedBirchForest, random: ptr Random): Feature {.impl: "mutatedbirchforest_getTreeFeature".} =
  if (random[].genrand_int32() and 0x8000000'u32) != 0:
    return self.decorator.superBirchFeature
  self.decorator.birchFeature

proc destruct(self: MutatedBirchForest) {.impl: "mutatedbirchforest_destruct".} =
  discard
