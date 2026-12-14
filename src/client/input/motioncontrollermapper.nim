import api

proc construct(self: MotionControllerMapper) {.impl: "motioncontrollermapper_construct".} =
  construct(GameControllerMapper(self))

proc getInputMode(self: MotionControllerMapper): int32 {.impl: "motioncontrollermapper_getInputMode".} =
  4

proc getGameControllers(self: MotionControllerMapper): seq[GameController] {.impl: "motioncontrollermapper_getGameControllers".} =
  GameControllerManager.sMotionControllerManager.getGameControllersInUse()

proc getGameControllerMapping(self: MotionControllerMapper, mapping: InputMapping): ptr GameControllerInputMapping {.impl: "motioncontrollermapper_getGameControllerMapping".} =
  unsafeAddr mapping.motionControllerMapping

proc destruct(self: MotionControllerMapper) {.impl: "motioncontrollermapper_destruct".} =
  GameControllerMapper_destruct(self)
