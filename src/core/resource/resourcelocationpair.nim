import api

proc destruct(self: var ResourceLocationPair) {.impl: "resourcelocationpair_destruct".} =
  discard

proc construct(self: var ResourceLocationPair, other: ResourceLocationPair) {.impl: "resourcelocationpair_construct".} =
  self = other

proc construct(self: var ResourceLocationPair, location: ResourceLocation, identity: PackIdVersion) {.impl: "resourcelocationpair_constructV2".} =
  self.location = location
  self.identity = identity
