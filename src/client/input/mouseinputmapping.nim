import api

proc destruct(self: var MouseInputMapping) {.impl: "mouseinputmapping_destruct".} =
  self = default(MouseInputMapping)

proc assign(self: var MouseInputMapping, other: MouseInputMapping) {.impl: "mouseinputmapping_assign".} =
  self = other

proc construct(self: var MouseInputMapping, other: MouseInputMapping) {.impl: "mouseinputmapping_construct".} =
  self = other
