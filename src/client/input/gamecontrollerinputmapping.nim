import api

proc destruct(self: var GameControllerInputMapping) {.impl: "gamecontrollerinputmapping_destruct".} =
  self = default(GameControllerInputMapping)

proc construct(self: var GameControllerInputMapping, other: GameControllerInputMapping) {.impl: "gamecontrollerinputmapping_construct".} =
  self = other
