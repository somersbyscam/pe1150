import api

proc construct(self: GamePadMapper) {.impl: "gamepadmapper_construct".} =
  construct(GameControllerMapper(self))

proc getInputMode(self: GamePadMapper): int32 {.impl: "gamepadmapper_getInputMode".} =
  3

proc getGameControllers(self: GamePadMapper): seq[GameController] {.impl: "gamepadmapper_getGameControllers".} =
  GameControllerManager.sGamePadManager.getGameControllersInUse()

proc getGameControllerMapping(self: GamePadMapper, mapping: InputMapping): ptr GameControllerInputMapping {.impl: "gamepadmapper_getGameControllerMapping".} =
  unsafeAddr mapping.gamePadMapping

proc destruct(self: GamePadMapper) {.impl: "gamepadmapper_destruct".} =
  GameControllerMapper_destruct(self)
