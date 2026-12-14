import api

proc destruct(self: GameControllerMapper) {.impl: "gamecontrollermapper_destruct".} =
  self.buttonBindings.clear()
  self.triggerBindings.clear()
  self.directionBindings.clear()
  self.stickButtonBindings.clear()
  self.remappableNames.clear()
  self.stickTurnData = @[]

proc construct(self: GameControllerMapper) {.impl: "gamecontrollermapper_construct".} =
  construct(InputDeviceMapper(self))
  self.lastTime = 0

proc GameControllerMapper_getGameControllerMapping(self: GameControllerMapper, mapping: InputMapping): ptr GameControllerInputMapping {.impl: "gamecontrollermapper_GameControllerMappergetGameControllerMapping".} =
  unsafeAddr mapping.gamePadMapping

proc buttonState(down: bool): ButtonState =
  ButtonState(int32(down))

proc elapsed(self: GameControllerMapper): float64 =
  if zfEq(self.lastTime, 0.0):
    self.lastTime = getTimeS()
  let now = getTimeS()
  let previous = self.lastTime
  self.lastTime = now
  now - previous

proc tickTurnNow(self: GameControllerMapper, queue: var InputEventQueue) =
  let delta = self.elapsed()
  if self.stickTurnData.len != 0:
    let dt = float32(delta) * 0.45'f32
    for d in self.stickTurnData:
      var x = 0'f32
      var y = 0'f32
      if d.active:
        x = d.x
        y = d.y
      x = x * dt
      y = y * dt
      if zfNe(y, 0'f32) or zfNe(x, 0'f32):
        queue.enqueueDirection(DirectionId(1), x, y, FocusImpact(1), d.controllerId)

proc tickNow(self: GameControllerMapper, queue: var InputEventQueue): bool =
  result = false
  for c in self.getGameControllers():
    if c != nil:
      while c.next():
        let ev = c.getNextEvent()
        if ev.kind == 0:
          self.handleButtonEvent(queue, ev.button, ev.controllerId)
        elif ev.kind == 1:
          self.handleStickEvent(queue, ev.stick, ev.controllerId)
        elif ev.kind == 2:
          self.handleTriggerEvent(queue, ev.trigger, ev.controllerId)
        result = true
  self.tickTurnNow(queue)

proc setMapping(self: GameControllerMapper, queue: var InputEventQueue, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, mapping: InputMapping) {.impl: "gamecontrollermapper_setMapping".} =
  let m = self.getGameControllerMapping(mapping)
  let oldTriggers = self.triggerBindings
  self.buttonBindings.clear()
  self.triggerBindings.clear()
  self.directionBindings.clear()
  self.stickButtonBindings.clear()
  for b in m[].buttonBindings:
    let id = nameRegistry.getNameId(b.name)
    self.buttonBindings.mgetOrPut(b.button, @[]).add id
    if b.unk8:
      self.remappableNames.incl id
  for t in m[].triggerBindings:
    let id = nameRegistry.getNameId(t.name)
    var pressed = false
    let old = oldTriggers.getOrDefault(t.trigger)
    if old.len != 0:
      pressed = old[^1].pressed
    self.triggerBindings.mgetOrPut(t.trigger, @[]).add GameControllerMapperTriggerState(nameId: id, pressed: pressed, threshold: t.threshold)
  for s in m[].stickBindings:
    self.directionBindings.mgetOrPut(s.stick, @[]).add GameControllerMapperDirectionAttributes(
      directionId: s.directionId,
      xSign: (if s.invertX: -1'i32 else: 1'i32),
      ySign: (if s.invertY: -1'i32 else: 1'i32),
      isTurn: s.stick == m.turnStick)
  for e in m.stickButtonBindings:
    let id = nameRegistry.getNameId(e.name)
    self.stickButtonBindings.mgetOrPut(e.stick, @[]).add id
    if e.flag:
      self.remappableNames.incl id

proc tick(self: GameControllerMapper, queue: var InputEventQueue): bool {.impl: "gamecontrollermapper_tick".} =
  self.tickNow(queue)

proc handleButtonEvent(self: GameControllerMapper, queue: var InputEventQueue, event: GameControllerButtonEvent, controllerId: int32) {.impl: "gamecontrollermapper_handleButtonEvent".} =
  let down = int32(event.state) == 1
  if int32(self.bindingMode) == 3:
    queue.enqueueRawInput(event.button, RawInputType(7), buttonState(down), controllerId, event.allowRemap)
  elif int32(self.bindingMode) == 2:
    queue.enqueueRawInput(event.button, RawInputType(5), buttonState(down), controllerId, event.allowRemap)
  else:
    let ids = self.buttonBindings.getOrDefault(event.button)
    for i in countdown(ids.high, 0):
      queue.enqueueButton(ids[i], buttonState(down), ids[i] in self.remappableNames, FocusImpact(1), controllerId)

proc handleTriggerEvent(self: GameControllerMapper, queue: var InputEventQueue, event: GameControllerTriggerEvent, controllerId: int32) {.impl: "gamecontrollermapper_handleTriggerEvent".} =
  if int32(self.bindingMode) == 3:
    if not (0.5'f32 >= event.value):
      queue.enqueueRawInput(event.trigger, RawInputType(8), buttonState(true), controllerId, true)
  elif int32(self.bindingMode) == 2:
    if not (0.5'f32 >= event.value):
      queue.enqueueRawInput(event.trigger, RawInputType(6), buttonState(true), controllerId, true)
  else:
    let count = self.triggerBindings.getOrDefault(event.trigger).len
    for i in countdown(count - 1, 0):
      let node = self.triggerBindings.getOrDefault(event.trigger)[i]
      let pressed = node.threshold < event.value
      if pressed != node.pressed:
        queue.enqueueButton(node.nameId, buttonState(pressed), node.nameId in self.remappableNames, FocusImpact(1), controllerId)
        self.triggerBindings.mgetOrPut(event.trigger, @[])[i].pressed = pressed

proc handleStickEvent(self: GameControllerMapper, queue: var InputEventQueue, event: GameControllerStickEvent, controllerId: int32) {.impl: "gamecontrollermapper_handleStickEvent".} =
  let attrs = self.directionBindings.getOrDefault(event.stick)
  for i in countdown(attrs.high, 0):
    let a = attrs[i]
    let x = float32(a.xSign) * event.x
    let y = float32(a.ySign) * event.y
    var id = a.directionId
    if a.isTurn:
      var found = false
      for t in self.stickTurnData.mitems:
        if t.controllerId == controllerId:
          t.x = x
          t.y = y
          t.active = int32(event.state) != 2
          found = true
          break
      if not found:
        self.stickTurnData.add GamepadStickTurnData(active: int32(event.state) != 2, x: x, y: y, controllerId: controllerId)
      id = DirectionId(3)
    queue.enqueueDirection(id, x, y, FocusImpact(1), controllerId)
  let ids = self.stickButtonBindings.getOrDefault(event.stick)
  for i in countdown(ids.high, 0):
    queue.enqueueButton(ids[i], buttonState(int32(event.state) == 2), ids[i] in self.remappableNames, FocusImpact(1), -1)

proc tickTurn(self: GameControllerMapper, queue: var InputEventQueue) {.impl: "gamecontrollermapper_tickTurn".} =
  self.tickTurnNow(queue)

proc getInputMode(self: GameControllerMapper): int32 {.impl: "gamecontrollermapper_getInputMode".} =
  3

proc getDeltaTime(self: GameControllerMapper): float32 {.impl: "gamecontrollermapper_getDeltaTime".} =
  float32(self.elapsed())
