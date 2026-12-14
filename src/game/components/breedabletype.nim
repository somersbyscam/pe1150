import api

proc destruct(self: var BreedableType) {.impl: "breedabletype_destruct".} = discard

proc construct(self: var BreedableType) {.impl: "breedabletype_construct".} =
  self.mateType = ""
  self.babyType = ""
  self.breedEvent.filter.environment.every.unk4 = 1.0
  self.breedEvent.filter.environment.every.unk8 = 0x1000000
  self.breedEvent.filter.environment.any.unk4 = 1.0
  self.breedEvent.filter.environment.any.unk8 = 0x1000000

proc construct(self: var BreedableType, other: BreedableType) {.impl: "breedabletype_constructV2".} = self = other
