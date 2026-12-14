import api

proc push(self: var InputEventQueue, ev: InputEvent) =
  self.events.add ev

proc construct(self: var InputEventQueue) {.impl: "inputeventqueue_construct".} =
  self.events = @[]

proc destruct(self: var InputEventQueue) {.impl: "inputeventqueue_destruct".} =
  self.events = @[]

proc enqueueButtonPressAndRelease(self: var InputEventQueue, buttonId: int16, focusImpact: FocusImpact) {.impl: "inputeventqueue_enqueueButtonPressAndRelease".} =
  var ev = InputEvent(kind: InputEventType.Button, focusImpact: focusImpact)
  ev.button.id = buttonId
  ev.button.state = ButtonState(1)
  ev.button.allowRemap = false
  ev.controllerId = 0
  self.push ev
  ev.button.state = ButtonState(0)
  self.push ev

proc enqueueButton(self: var InputEventQueue, buttonId: int16, state: ButtonState, allowRemap: bool, focusImpact: FocusImpact, controllerId: int32) {.impl: "inputeventqueue_enqueueButton".} =
  var ev = InputEvent(kind: InputEventType.Button, focusImpact: focusImpact, controllerId: controllerId)
  ev.button.id = buttonId
  ev.button.state = state
  ev.button.allowRemap = allowRemap
  self.push ev

proc enqueueTextChar(self: var InputEventQueue, text: string, keyboardClosed: bool, focusImpact: FocusImpact) {.impl: "inputeventqueue_enqueueTextChar".} =
  var ev = InputEvent(kind: InputEventType.TextChar, focusImpact: focusImpact, controllerId: -1)
  let n = min(text.len, 4)
  for i in 0 ..< n:
    ev.textChar[i] = text[i]
  ev.textChar[n] = '\0'
  ev.textCharFlag = keyboardClosed
  self.push ev

proc enqueueCaretLocation(self: var InputEventQueue, caretLocation: int32, focusImpact: FocusImpact) {.impl: "inputeventqueue_enqueueCaretLocation".} =
  var ev = InputEvent(kind: InputEventType.CaretLocation, focusImpact: focusImpact)
  ev.caret.caretLocation = caretLocation
  ev.controllerId = 0
  self.push ev

proc enqueuePointerLocation(self: var InputEventQueue, inputMode: InputMode, x: int16, y: int16, focusImpact: FocusImpact, forceMotionless: bool) {.impl: "inputeventqueue_enqueuePointerLocation".} =
  var ev = InputEvent(kind: InputEventType.PointerLocation, focusImpact: focusImpact, controllerId: -1)
  ev.pointerMode = inputMode
  ev.pointerX = x
  ev.pointerY = y
  ev.pointerFlag = forceMotionless
  self.push ev

proc enqueueDirection(self: var InputEventQueue, directionId: DirectionId, x: float32, y: float32, focusImpact: FocusImpact, controllerId: int32) {.impl: "inputeventqueue_enqueueDirection".} =
  var ev = InputEvent(kind: InputEventType.Direction, focusImpact: focusImpact, controllerId: controllerId)
  ev.direction.id = directionId
  ev.direction.x = x
  ev.direction.y = y
  self.push ev

proc enqueueVector(self: var InputEventQueue, vectorId: int16, x: float32, y: float32, z: float32, focusImpact: FocusImpact) {.impl: "inputeventqueue_enqueueVector".} =
  var ev = InputEvent(kind: InputEventType.Vector, focusImpact: focusImpact, controllerId: -1)
  ev.vector.id = vectorId
  ev.vector.x = x
  ev.vector.y = y
  ev.vector.z = z
  self.push ev

proc enqueueRawInput(self: var InputEventQueue, id: int32, rawType: RawInputType, state: ButtonState, controllerId: int32, allowRemap: bool) {.impl: "inputeventqueue_enqueueRawInput".} =
  var ev = InputEvent(kind: InputEventType.RawInput, focusImpact: FocusImpact(0), controllerId: controllerId)
  ev.raw.id = id
  ev.raw.state = state
  ev.raw.rawType = rawType
  ev.raw.allowRemap = allowRemap
  self.push ev

proc nextEvent(self: var InputEventQueue, ev: var InputEvent): bool {.impl: "inputeventqueue_nextEvent".} =
  if self.events.len == 0:
    return false
  ev = self.events[0]
  self.events.delete(0)
  true
