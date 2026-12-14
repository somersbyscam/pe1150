import api

proc destruct(self: var GGVInputMapping) {.impl: "ggvinputmapping_destruct".} =
  self = default(GGVInputMapping)

proc construct(self: var GGVInputMapping, other: GGVInputMapping) {.impl: "ggvinputmapping_construct".} =
  self = other
