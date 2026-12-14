import api

proc construct(self: var MouseDevice) {.impl: "mousedevice_construct".} =
  self.index = -1
  self.x = 0
  self.y = 0
  self.dx = -9999
  self.dy = -9999
  self.oldX = 0
  self.oldY = 0
  for i in 0 .. 4:
    self.buttonStates[i] = '\0'
  self.inputs = @[]
  self.firstMovementType = 0

proc reset(self: var MouseDevice) {.impl: "mousedevice_reset".} =
  self.index = -1
  self.inputs.setLen(0)
  self.buttonStates[4] = '\0'

proc getButtonState(self: var MouseDevice, button: int32): int32 {.impl: "mousedevice_getButtonState".} =
  if uint32(button - 1) < 4:
    return int32(cast[int8](self.buttonStates[button]))
  0

proc isButtonDown(self: var MouseDevice, button: int32): bool {.impl: "mousedevice_isButtonDown".} =
  if uint32(button - 1) < 4:
    return self.buttonStates[button] != '\0'
  false

proc wasFirstMovement(self: var MouseDevice): bool {.impl: "mousedevice_wasFirstMovement".} =
  self.firstMovementType == 1

proc getX(self: var MouseDevice): int32 {.impl: "mousedevice_getX".} =
  int32(self.x)

proc getY(self: var MouseDevice): int32 {.impl: "mousedevice_getY".} =
  int32(self.y)

proc getDX(self: var MouseDevice): int32 {.impl: "mousedevice_getDX".} =
  if self.dx == -9999:
    return int32(cast[int16](cast[uint16](self.x) - cast[uint16](self.oldX)))
  int32(self.dx)

proc getDY(self: var MouseDevice): int32 {.impl: "mousedevice_getDY".} =
  if self.dy == -9999:
    return int32(cast[int16](cast[uint16](self.y) - cast[uint16](self.oldY)))
  int32(self.dy)

proc reset2(self: var MouseDevice) {.impl: "mousedevice_reset2".} =
  self.oldX = self.x
  self.oldY = self.y
  self.dx = -9999
  self.dy = -9999

proc next(self: var MouseDevice): bool {.impl: "mousedevice_next".} =
  if self.index + 1 < int32(self.inputs.len):
    inc self.index
    return true
  false

proc rewind(self: var MouseDevice) {.impl: "mousedevice_rewind".} =
  self.index = -1

proc getEventButtonState(self: var MouseDevice): bool {.impl: "mousedevice_getEventButtonState".} =
  if self.index < 0 or self.index >= self.inputs.len:
    return false
  self.inputs[self.index].data == '\1'

proc getEventButton(self: var MouseDevice): int32 {.impl: "mousedevice_getEventButton".} =
  if self.index < 0 or self.index >= self.inputs.len:
    return 0
  int32(cast[int8](self.inputs[self.index].action))

proc getEvent(self: var MouseDevice): ptr MouseAction {.impl: "mousedevice_getEvent".} =
  let items = cast[ptr UncheckedArray[MouseAction]](if self.inputs.len > 0: addr self.inputs[0] else: nil)
  addr items[self.index]

proc feed(self: var MouseDevice, action: char, data: char, x: int16, y: int16) {.impl: "mousedevice_feed".} =
  self.feed(action, data, x, y, 0, 0, false)

proc feed(self: var MouseDevice, action: char, data: char, x: int16, y: int16, dx: int16, dy: int16, forceMotionless: bool) {.impl: "mousedevice_feedV2".} =
  self.inputs.add MouseAction(x: x, y: y, dx: dx, dy: dy, action: action, data: data, pointerId: 0, forceMotionless: forceMotionless)
  if action == '\0':
    if self.dx == -9999:
      self.dx = 0
      self.dy = 0
    self.dx = cast[int16](int32(self.dx) + int32(dx))
    self.dy = cast[int16](int32(self.dy) + int32(dy))
    self.firstMovementType = if self.firstMovementType == -1: 1 else: 0
  else:
    if action == '\4':
      let ox = self.oldX
      let oy = self.oldY
      self.inputs.add MouseAction(x: ox, y: oy, action: '\0', data: '\0', pointerId: 0, forceMotionless: true)
      if self.dx == -9999:
        self.dx = 0
        self.dy = 0
      self.firstMovementType = if self.firstMovementType == -1: 1 else: 0
      self.oldX = self.x
      self.oldY = self.y
      self.x = ox
      self.y = oy
    if ord(action) >= 0 and ord(action) < 5:
      self.buttonStates[ord(action)] = data
    if action == '\4':
      return
    if action == '\1':
      self.firstMovementType = -1
  self.oldX = self.x
  self.oldY = self.y
  self.x = x
  self.y = y

proc destruct(self: var MouseDevice) {.impl: "mousedevice_destruct".} =
  self.inputs = @[]
