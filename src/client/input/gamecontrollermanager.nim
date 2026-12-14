import api

proc destruct(self: var GameControllerManager) {.impl: "gamecontrollermanager_destruct".} =
  self.controllers = @[]

proc construct(self: var GameControllerManager) {.impl: "gamecontrollermanager_construct".} =
  self.lastActiveControllerId = -1
  self.maxButtons = 0xe
  self.controllers = @[]
  for i in 0 ..< 4:
    var c: GameController
    new(c)
    construct(c)
    self.controllers.add c

proc markInUse(self: var GameControllerManager, controllerId: int32) =
  if controllerId != -1 and self.lastActiveControllerId != controllerId:
    for i in 0 ..< self.controllers.len:
      self.controllers[i].setUsed(controllerId == i)

proc feedButton(self: var GameControllerManager, controllerId: int32, button: int32, state: GameControllerButtonState, allowRemap: bool) {.impl: "gamecontrollermanager_feedButton".} =
  self.markInUse(controllerId)
  if controllerId >= 0 and controllerId < self.controllers.len:
    self.controllers[controllerId].feedButton(button, state, allowRemap, controllerId)

proc setGameControllerInUse(self: var GameControllerManager, controllerId: int32) {.impl: "gamecontrollermanager_setGameControllerInUse".} =
  if controllerId != -1 and self.lastActiveControllerId != controllerId:
    for i in 0 ..< self.controllers.len:
      self.controllers[i].setUsed(controllerId == i)

proc feedStick(self: var GameControllerManager, controllerId: int32, stick: int32, state: GameControllerStickState, x: float32, y: float32) {.impl: "gamecontrollermanager_feedStick".} =
  self.markInUse(controllerId)
  if controllerId >= 0 and controllerId < self.controllers.len:
    self.controllers[controllerId].feedStick(stick, state, x, y, controllerId)

proc feedTrigger(self: var GameControllerManager, controllerId: int32, trigger: int32, value: float32) {.impl: "gamecontrollermanager_feedTrigger".} =
  self.markInUse(controllerId)
  if controllerId >= 0 and controllerId < self.controllers.len:
    self.controllers[controllerId].feedTrigger(trigger, value)

proc getGameController(self: var GameControllerManager, controllerId: int32): GameController {.impl: "gamecontrollermanager_getGameController".} =
  if controllerId < 0:
    return nil
  if self.controllers.len <= controllerId:
    self.controllers.setLen(controllerId + 1)
    var c: GameController
    new(c)
    construct(c)
    self.controllers[controllerId] = c
  self.controllers[controllerId]

proc getLastActiveGameController(self: var GameControllerManager): GameController {.impl: "gamecontrollermanager_getLastActiveGameController".} =
  if self.lastActiveControllerId < 0 or self.lastActiveControllerId >= self.controllers.len:
    return nil
  self.controllers[self.lastActiveControllerId]

proc getLastActiveGameControllerId(self: var GameControllerManager): int32 {.impl: "gamecontrollermanager_getLastActiveGameControllerId".} =
  self.lastActiveControllerId

proc getConnectedGameControllers(self: var GameControllerManager): seq[GameController] {.impl: "gamecontrollermanager_getConnectedGameControllers".} =
  for c in self.controllers:
    if c != nil and c.isConnected():
      result.add c

proc getGameControllersInUse(self: var GameControllerManager): seq[GameController] {.impl: "gamecontrollermanager_getGameControllersInUse".} =
  for c in self.controllers:
    if c != nil and c.isInUse():
      result.add c

proc setMaxGameControllerButtons(self: var GameControllerManager, count: uint32) {.impl: "gamecontrollermanager_setMaxGameControllerButtons".} =
  self.maxButtons = count

proc setGameControllerConnected(self: var GameControllerManager, controllerId: int32, connected: bool) {.impl: "gamecontrollermanager_setGameControllerConnected".} =
  if controllerId >= 0 and controllerId < self.controllers.len:
    self.controllers[controllerId].setConnected(connected)
