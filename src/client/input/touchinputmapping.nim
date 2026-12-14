import api

proc construct(self: var TouchInputMapping, other: TouchInputMapping) {.impl: "touchinputmapping_construct".} =
  self = other

proc construct(self: var TouchInputMapping) {.impl: "touchinputmapping_constructV2".} =
  self = default(TouchInputMapping)

proc destruct(self: var TouchInputMapping) {.impl: "touchinputmapping_destruct".} =
  self = default(TouchInputMapping)
