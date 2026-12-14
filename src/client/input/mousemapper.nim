import api

proc construct(self: MouseMapper) {.impl: "mousemapper_construct".} =
  construct(InputDeviceMapper(self))
  self.scrollSign = -1

proc setMapping(self: MouseMapper, queue: var InputEventQueue, bindingFactory: BindingFactory, nameRegistry: var NameRegistry, mapping: InputMapping) {.impl: "mousemapper_setMapping".} =
  self.buttonBindings.clear()
  let m = mapping.mouseMapping
  for b in m.buttonBindings:
    let id = nameRegistry.getNameId(b.name)
    self.buttonBindings.mgetOrPut(b.button, @[]).add id
  self.scrollUpNames.setLen(0)
  for n in m.unkc:
    self.scrollUpNames.add nameRegistry.getNameId(n)
  self.scrollDownNames.setLen(0)
  for n in m.unk18:
    self.scrollDownNames.add nameRegistry.getNameId(n)
  self.scrollSign = if m.invertY: 1 else: -1

proc tick(self: MouseMapper, queue: var InputEventQueue): bool {.impl: "mousemapper_tick".} =
  if not Mouse.next():
    return false
  while true:
    let ev = Mouse.getEvent()
    let action = int32(cast[int8](ev.action))
    let data = int32(cast[int8](ev.data))
    if cast[uint8](action - 1) < 3'u8:
      if int32(self.bindingMode) == 1:
        queue.enqueueRawInput(action, RawInputType(1), ButtonState(int32(ev.data == '\1')), 0, true)
      else:
        let ids = self.buttonBindings.getOrDefault(action)
        for i in countdown(ids.high, 0):
          queue.enqueueButton(ids[i], ButtonState(int32(ev.data == '\1')), false, FocusImpact(2), -1)
    elif action == 0:
      if ev.dx == 0 and ev.dy == 0:
        queue.enqueuePointerLocation(InputMode(1), ev.x, ev.y, FocusImpact(2), ev.forceMotionless)
      else:
        let k = 1.0'f32 / float32(self.windowWidth)
        queue.enqueueDirection(DirectionId(1), float32(int32(ev.dx)) * k, k * float32(int32(ev.dy) * self.scrollSign), FocusImpact(2), -1)
    elif action == 4:
      if data > 0:
        for id in self.scrollUpNames:
          queue.enqueueButtonPressAndRelease(id, FocusImpact(2))
      elif data < 0:
        for id in self.scrollDownNames:
          queue.enqueueButtonPressAndRelease(id, FocusImpact(2))
      var scroll = 0'f32
      if data != 0:
        if data < 0:
          scroll = float32(-data) * -0.0078125'f32
        else:
          scroll = float32(data) * 0.007874015718698502'f32
      queue.enqueueDirection(DirectionId(2), 0'f32, scroll, FocusImpact(2), -1)
    if not Mouse.next():
      return true

proc getMouseScrollMagnitude(self: MouseMapper, delta: char): float32 {.impl: "mousemapper_getMouseScrollMagnitude".} =
  let d = int32(cast[int8](delta))
  if d == 0: 0'f32
  elif d < 0: float32(-d) * -0.0078125'f32
  else: float32(d) * 0.007874015718698502'f32

proc clearInputDeviceQueue(self: MouseMapper) {.impl: "mousemapper_clearInputDeviceQueue".} =
  Mouse.reset()
  Mouse.reset2()

proc getInputMode(self: MouseMapper): int32 {.impl: "mousemapper_getInputMode".} =
  1

proc getCursorPos(self: MouseMapper, x: var float32, y: var float32) {.impl: "mousemapper_getCursorPos".} =
  x = float32(int16(Mouse.getX()))
  y = float32(int16(Mouse.getY()))

proc destruct(self: MouseMapper) {.impl: "mousemapper_destruct".} =
  self.buttonBindings.clear()
  self.scrollUpNames = @[]
  self.scrollDownNames = @[]
  InputDeviceMapper_destruct(self)
