import api

proc construct(self: GameController) {.impl: "gamecontroller_construct".} =
  self.events = @[]
  self.connected = false
  self.inUse = false

proc next(self: GameController): bool {.impl: "gamecontroller_next".} =
  self.events.len != 0

proc getNextEvent(self: GameController): GameControllerEvent {.impl: "gamecontroller_getNextEvent".} =
  if self.events.len == 0:
    return
  result = self.events[0]
  self.events.delete(0)

proc isConnected(self: GameController): bool {.impl: "gamecontroller_isConnected".} =
  self.connected

proc isInUse(self: GameController): bool {.impl: "gamecontroller_isInUse".} =
  self.inUse

proc setConnected(self: GameController, connected: bool) {.impl: "gamecontroller_setConnected".} =
  if not connected and self.connected:
    self.clearInput()
  self.connected = connected

proc clearInput(self: GameController) {.impl: "gamecontroller_clearInput".} =
  if not self.inUse:
    return
  var ev: GameControllerEvent
  ev.kind = 2
  self.events.add ev
  ev.trigger.trigger = 1
  if self.inUse:
    self.events.add ev
    ev = GameControllerEvent(kind: 1)
    ev.stick.state = GameControllerStickState(2)
    if self.inUse:
      self.events.add ev
      ev.stick.stick = 1
      if self.inUse:
        self.events.add ev
  for i in 0'i32 ..< 0x20'i32:
    if self.inUse:
      var b = GameControllerEvent(kind: 0)
      b.button.button = i
      self.events.add b

proc setUsed(self: GameController, used: bool) {.impl: "gamecontroller_setUsed".} =
  self.inUse = used

proc feedButton(self: GameController, button: int32, state: GameControllerButtonState, allowRemap: bool, controllerId: int32) {.impl: "gamecontroller_feedButton".} =
  if self.inUse:
    var ev = GameControllerEvent(kind: 0, controllerId: controllerId)
    ev.button.button = button
    ev.button.state = state
    ev.button.allowRemap = allowRemap
    self.events.add ev

proc feedStick(self: GameController, stick: int32, state: GameControllerStickState, x: float32, y: float32, controllerId: int32) {.impl: "gamecontroller_feedStick".} =
  if self.inUse:
    var ev = GameControllerEvent(kind: 1, controllerId: controllerId)
    ev.stick.stick = stick
    ev.stick.state = state
    ev.stick.x = x
    ev.stick.y = y
    self.events.add ev

proc feedTrigger(self: GameController, trigger: int32, value: float32) {.impl: "gamecontroller_feedTrigger".} =
  if self.inUse:
    var ev = GameControllerEvent(kind: 2)
    ev.trigger.trigger = trigger
    ev.trigger.value = value
    self.events.add ev
