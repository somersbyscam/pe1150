import api

proc construct(self: InputHandler, bindingFactory: BindingFactory, mappingFactory: InputMappingFactory, inputMode: InputMode) {.impl: "inputhandler_construct".} =
  self.bindingFactory = bindingFactory
  self.inputMode = inputMode
  self.unk9c = 0
  self.unka0 = 0
  self.suspendInput = false
  self.disableInput = false
  new(self.nameRegistry)
  construct(self.nameRegistry[], true)
  new(self.eventQueue)
  construct(self.eventQueue[])
  self.mappingFactory = mappingFactory
  new(self.chordTracker)
  construct(self.chordTracker[], self.eventQueue[], self.nameRegistry[])

proc destruct(self: InputHandler) {.impl: "inputhandler_destruct".} =
  self.downButtons.clear()
  self.mappingStack = @[]
  self.deviceMappers = @[]
  if self.chordTracker != nil:
    destruct(self.chordTracker[])
  self.chordTracker = nil
  if self.eventQueue != nil:
    destruct(self.eventQueue[])
  self.eventQueue = nil
  self.nameRegistry = nil
  self.rawInputHandler = nil
  self.vectorHandlers = @[]
  self.directionHandlers.clear()
  self.pointerLocationHandlers = @[]
  self.caretLocationHandlers = @[]
  self.textCharHandlers = @[]
  self.buttonUpHandlers.clear()
  self.buttonDownHandlers.clear()
  self.inputModeHandlers = @[]

proc render(self: InputHandler, context: InputRenderContext) {.impl: "inputhandler_render".} =
  for m in self.deviceMappers:
    if int32(self.inputMode) == m.getInputMode():
      m.render(context)

proc tick(self: InputHandler, client: ClientInstance) {.impl: "inputhandler_tick".} =
  var newMode = 0'i32
  for m in self.deviceMappers:
    if m.tick(self.eventQueue[]):
      let mode = m.getInputMode()
      if mode != 0:
        newMode = mode
  if newMode != 0 and newMode != int32(self.inputMode):
    self.inputMode = InputMode(newMode)
    for h in self.inputModeHandlers:
      h(InputMode(newMode), client)
  var pending: seq[InputEvent]
  var ev: InputEvent
  while self.eventQueue[].nextEvent(ev):
    if ev.kind == InputEventType.Button:
      let st = int32(ev.button.state) and 0xff
      if st == 0:
        self.downButtons.excl(ev.button.id)
        if ev.button.allowRemap and self.downButtons.len != 0:
          continue
      elif st == 1:
        if ev.button.id in self.downButtons:
          continue
        self.downButtons.incl(ev.button.id)
    pending.add ev
  var i = 0
  while i < pending.len:
    let e = pending[i]
    inc i
    case e.kind
    of InputEventType.Button:
      self.handleButtonEvent(e.button, e.focusImpact, client)
    of InputEventType.PointerLocation:
      if e.pointerMode == self.inputMode:
        var data: PointerLocationEventData
        data.unk0 = int32(e.pointerMode)
        data.x = e.pointerX
        data.y = e.pointerY
        data.flag = e.pointerFlag
        for h in self.pointerLocationHandlers:
          h(data, e.focusImpact, client)
    of InputEventType.TextChar:
      for h in self.textCharHandlers:
        var text = ""
        for c in e.textChar:
          if c == '\0': break
          text.add c
        h(text, e.textCharFlag, e.focusImpact, client)
    of InputEventType.CaretLocation:
      for h in self.caretLocationHandlers:
        h(e.caret.caretLocation, e.focusImpact, client)
    of InputEventType.Direction:
      self.handleDirectionEvent(e.direction, e.focusImpact, client)
    of InputEventType.Vector:
      for h in self.vectorHandlers:
        h(e.vector.id, e.vector.x, e.vector.y, e.vector.z, e.focusImpact, client)
    of InputEventType.RawInput:
      self.rawInputHandler(e.raw.id, e.raw.rawType, e.raw.state, e.raw.allowRemap, client)

proc handleInputModeChange(self: InputHandler, mode: InputMode, client: ClientInstance) {.impl: "inputhandler_handleInputModeChange".} =
  for h in self.inputModeHandlers:
    h(mode, client)

proc handleButtonEvent(self: InputHandler, data: ButtonEventData, focusImpact: FocusImpact, client: ClientInstance) {.impl: "inputhandler_handleButtonEvent".} =
  if self.disableInput:
    return
  if self.chordTracker[].trackButtonEvent(data.id, data.state) == 2:
    return
  let handlers =
    if (int32(data.state) and 0xff) == 1: self.buttonDownHandlers.getOrDefault(data.id)
    else: self.buttonUpHandlers.getOrDefault(data.id)
  for h in handlers:
    if not self.suspendInput or not h.suspendable:
      h.handler(focusImpact, client)

proc handlePointerLocationEvent(self: InputHandler, data: PointerLocationEventData, focusImpact: FocusImpact, client: ClientInstance) {.impl: "inputhandler_handlePointerLocationEvent".} =
  if data.unk0 == int32(self.inputMode):
    for h in self.pointerLocationHandlers:
      h(data, focusImpact, client)

proc handleTextCharEvent(self: InputHandler, data: TextCharEventData, focusImpact: FocusImpact, client: ClientInstance) {.impl: "inputhandler_handleTextCharEvent".} =
  for h in self.textCharHandlers:
    var text = ""
    for c in data.text:
      if c == '\0': break
      text.add c
    h(text, data.keyboardClosed, focusImpact, client)

proc handleCaretLocationEvent(self: InputHandler, data: CaretLocationData, focusImpact: FocusImpact, client: ClientInstance) {.impl: "inputhandler_handleCaretLocationEvent".} =
  for h in self.caretLocationHandlers:
    h(data.caretLocation, focusImpact, client)

proc handleDirectionEvent(self: InputHandler, data: DirectionEventData, focusImpact: FocusImpact, client: ClientInstance) {.impl: "inputhandler_handleDirectionEvent".} =
  let handlers = self.directionHandlers.getOrDefault(int32(data.id))
  for h in handlers:
    h(data.x, data.y, focusImpact, client)

proc handleVectorEvent(self: InputHandler, data: VectorEventData, focusImpact: FocusImpact, client: ClientInstance) {.impl: "inputhandler_handleVectorEvent".} =
  for h in self.vectorHandlers:
    h(data.id, data.x, data.y, data.z, focusImpact, client)

proc handleRawInputEvent(self: InputHandler, data: RawInputEventData, client: ClientInstance) {.impl: "inputhandler_handleRawInputEvent".} =
  if self.rawInputHandler != nil:
    self.rawInputHandler(data.id, data.rawType, data.state, data.allowRemap, client)

proc getCurrentInputMode(self: InputHandler): InputMode {.impl: "inputhandler_getCurrentInputMode".} =
  self.inputMode

proc setInputBindingMode(self: InputHandler, mode: InputBindingMode) {.impl: "inputhandler_setInputBindingMode".} =
  for m in self.deviceMappers:
    m.setBindingMode(mode)

proc setSuspendInput(self: InputHandler, suspend: bool) {.impl: "inputhandler_setSuspendInput".} =
  self.suspendInput = suspend

proc setDisableInput(self: InputHandler, disable: bool) {.impl: "inputhandler_setDisableInput".} =
  self.disableInput = disable

proc registerInputModeHandler(self: InputHandler, handler: proc (a0: InputMode, a1: ClientInstance) {.closure, raises: [].}) {.impl: "inputhandler_registerInputModeHandler".} =
  self.inputModeHandlers.add handler

proc registerButtonDownHandler(self: InputHandler, name: string, handler: proc (a0: FocusImpact, a1: ClientInstance) {.closure, raises: [].}, suspendable: bool) {.impl: "inputhandler_registerButtonDownHandler".} =
  let id = int16(self.nameRegistry[].getNameId(name))
  self.buttonDownHandlers.mgetOrPut(id, @[]).add InputHandlerButtonHandler(suspendable: suspendable, handler: handler)

proc registerButtonUpHandler(self: InputHandler, name: string, handler: proc (a0: FocusImpact, a1: ClientInstance) {.closure, raises: [].}, suspendable: bool) {.impl: "inputhandler_registerButtonUpHandler".} =
  let id = int16(self.nameRegistry[].getNameId(name))
  self.buttonUpHandlers.mgetOrPut(id, @[]).add InputHandlerButtonHandler(suspendable: suspendable, handler: handler)

proc registerTextCharHandler(self: InputHandler, handler: proc (a0: string, a1: bool, a2: FocusImpact, a3: ClientInstance) {.closure, raises: [].}) {.impl: "inputhandler_registerTextCharHandler".} =
  self.textCharHandlers.add handler

proc registerCaretLocationHandler(self: InputHandler, handler: proc (a0: int32, a1: FocusImpact, a2: ClientInstance) {.closure, raises: [].}) {.impl: "inputhandler_registerCaretLocationHandler".} =
  self.caretLocationHandlers.add handler

proc registerPointerLocationHandler(self: InputHandler, handler: proc (a0: PointerLocationEventData, a1: FocusImpact, a2: ClientInstance) {.closure, raises: [].}) {.impl: "inputhandler_registerPointerLocationHandler".} =
  self.pointerLocationHandlers.add handler

proc registerDirectionHandler(self: InputHandler, directionId: DirectionId, handler: proc (a0: float32, a1: float32, a2: FocusImpact, a3: ClientInstance) {.closure, raises: [].}) {.impl: "inputhandler_registerDirectionHandler".} =
  self.directionHandlers.mgetOrPut(int32(directionId), @[]).add handler

proc registerVectorHandler(self: InputHandler, handler: proc (a0: int16, a1: float32, a2: float32, a3: float32, a4: FocusImpact, a5: ClientInstance) {.closure, raises: [].}) {.impl: "inputhandler_registerVectorHandler".} =
  self.vectorHandlers.add handler

proc registerRawInputHandler(self: InputHandler, handler: proc (a0: int32, a1: RawInputType, a2: ButtonState, a3: bool, a4: ClientInstance) {.closure, raises: [].}) {.impl: "inputhandler_registerRawInputHandler".} =
  self.rawInputHandler = handler

proc registerInputDeviceMapper(self: InputHandler, mapper: InputDeviceMapper) {.impl: "inputhandler_registerInputDeviceMapper".} =
  self.deviceMappers.add mapper

proc getInputMappingStackSize(self: InputHandler): int32 {.impl: "inputhandler_getInputMappingStackSize".} =
  int32(self.mappingStack.len)

proc getCurrentInputMapping(self: InputHandler): string {.impl: "inputhandler_getCurrentInputMapping".} =
  if self.mappingStack.len == 0: ""
  else: self.mappingStack[^1]

proc pushInputMapping(self: InputHandler, name: string) {.impl: "inputhandler_pushInputMapping".} =
  let mapping = self.mappingFactory.getMapping(name)
  for m in self.deviceMappers:
    m.setMapping(self.eventQueue[], self.bindingFactory, self.nameRegistry[], mapping[])
  self.chordTracker[].setMapping(mapping.chordMappings)
  if self.mappingStack.len != 0:
    let old = self.mappingFactory.getMapping(self.mappingStack[^1])
    self.handleMappingChange(mapping, old)
  self.mappingStack.add name

proc handleMappingChange(self: InputHandler, newMapping: ptr InputMapping, oldMapping: ptr InputMapping) {.impl: "inputhandler_handleMappingChange".} =
  if self.mappingStack.len != 0:
    let buttons = oldMapping[].getButtonDifference(newMapping)
    let sticks = oldMapping[].getStickDifference(newMapping)
    for name in buttons:
      let id = self.nameRegistry[].getNameId(name)
      if id in self.downButtons:
        self.eventQueue[].enqueueButton(self.nameRegistry[].getNameId(name), ButtonState(0), false, FocusImpact(0), -1)
    for id in sticks:
      self.eventQueue[].enqueueDirection(id, 0, 0, FocusImpact(0), -1)

proc popInputMapping(self: InputHandler) {.impl: "inputhandler_popInputMapping".} =
  self.mappingStack.setLen(self.mappingStack.len - 1)
  if self.mappingStack.len != 0:
    let mapping = self.mappingFactory.getMapping(self.mappingStack[^1])
    for m in self.deviceMappers:
      m.setMapping(self.eventQueue[], self.bindingFactory, self.nameRegistry[], mapping[])
    self.chordTracker[].setMapping(mapping.chordMappings)

proc updateInputMapping(self: InputHandler, name: string) {.impl: "inputhandler_updateInputMapping".} =
  let old = self.mappingStack[^1]
  self.mappingStack.setLen(self.mappingStack.len - 1)
  self.pushInputMapping(name)
  let newMapping = self.mappingFactory.getMapping(name)
  let oldMapping = self.mappingFactory.getMapping(old)
  self.handleMappingChange(newMapping, oldMapping)

proc flushDownButtons(self: InputHandler) {.impl: "inputhandler_flushDownButtons".} =
  self.downButtons.clear()

proc updateInputMappingWithFlush(self: InputHandler, name: string) {.impl: "inputhandler_updateInputMappingWithFlush".} =
  self.updateInputMapping(name)
  self.downButtons.clear()

proc refreshInputMapping(self: InputHandler) {.impl: "inputhandler_refreshInputMapping".} =
  if self.mappingStack.len != 0:
    let name = self.mappingStack[^1]
    self.updateInputMapping(name)

proc clearInputDeviceQueues(self: InputHandler) {.impl: "inputhandler_clearInputDeviceQueues".} =
  for m in self.deviceMappers:
    m.clearInputDeviceQueue()

proc getButtonRegistry(self: InputHandler): ref NameRegistry {.impl: "inputhandler_getButtonRegistry".} =
  self.nameRegistry

proc getInputEventQueue(self: InputHandler): ref InputEventQueue {.impl: "inputhandler_getInputEventQueue".} =
  self.eventQueue

proc setWindowSize(self: InputHandler, width: int32, height: int32) {.impl: "inputhandler_setWindowSize".} =
  for m in self.deviceMappers:
    m.setWindowSize(width, height)

proc areButtonsDown(self: InputHandler): bool {.impl: "inputhandler_areButtonsDown".} =
  self.downButtons.len != 0
