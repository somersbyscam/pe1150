import api
import ui/components/controlhelpers

proc handleLicenseChanged(self: ScreenController) {.impl: "screencontroller_handleLicenseChanged".} =
  discard

proc setAssociatedBlockPos(self: ScreenController, pos: BlockPos) {.impl: "screencontroller_setAssociatedBlockPos".} =
  discard

proc setAssociatedEntityUniqueID(self: ScreenController, id: EntityUniqueID) {.impl: "screencontroller_setAssociatedEntityUniqueID".} =
  discard

proc getCallbackInterval(self: ScreenController): float32 {.impl: "screencontroller_getCallbackInterval".} =
  0.0'f32

proc onRender(self: ScreenController) {.impl: "screencontroller_onRender".} =
  discard

proc getEventProperties(self: ScreenController): pointer {.impl: "screencontroller_getEventProperties".} =
  addr ScreenController.getEventProperties

proc construct(self: ScreenController, registry: var NameRegistry) {.impl: "screencontroller_construct".} =
  self.nameRegistry = addr registry

proc destruct(self: ScreenController) {.impl: "screencontroller_destruct".} =
  discard

proc onOpen(self: ScreenController) {.impl: "screencontroller_onOpen".} =
  for c in self.subControllers:
    c.controlFactoryCreateCallback = self.controlFactoryCreateCallback
    c.controlFactoryDestroyCallback = self.controlFactoryDestroyCallback
    c.controlFactoryDestroyAllCallback = self.controlFactoryDestroyAllCallback
    c.onOpen()

proc setControlFactoryCreateCallback(self: ScreenController, callback: proc (a0: string, a1: UIPropertyBag) {.closure, raises: [].}) {.impl: "screencontroller_setControlFactoryCreateCallback".} =
  self.controlFactoryCreateCallback = callback

proc setControlFactoryDestroyCallback(self: ScreenController, callback: proc (a0: string, a1: string) {.closure, raises: [].}) {.impl: "screencontroller_setControlFactoryDestroyCallback".} =
  self.controlFactoryDestroyCallback = callback

proc setControlFactoryDestroyAllCallback(self: ScreenController, callback: proc (a0: string) {.closure, raises: [].}) {.impl: "screencontroller_setControlFactoryDestroyAllCallback".} =
  self.controlFactoryDestroyAllCallback = callback

proc onTerminate(self: ScreenController) {.impl: "screencontroller_onTerminate".} =
  for c in self.subControllers:
    c.onTerminate()

proc canExit(self: ScreenController): bool {.impl: "screencontroller_canExit".} =
  for c in self.subControllers:
    if not c.canExit():
      return false
  true

template payload(ev: var ScreenEvent, T: typedesc): untyped =
  cast[ptr T](addr ev.data[0])[]

proc handleEventImpl(self: ScreenController, ev: var ScreenEvent): uint32 {.impl: "screencontroller_handleEventImpl".} =
  case ev.kind
  of 1: self.handleButtonEvent(ev)
  of 4: self.handlePointerHeldEvent(payload(ev, PointerHeldScreenEventData))
  of 5: self.handleFocusMoveEvent(payload(ev, FocusMoveScreenEventData))
  of 7: self.handleInputModeChangedEvent(payload(ev, InputModeChangeScreenEventData))
  of 8: self.handleHoloInputModeChangedEvent(payload(ev, HoloInputModeChangeScreenEventData))
  of 0xc: self.handleTextEditEvent(payload(ev, TextEditScreenEventData))
  of 0xd: self.handleToggleChangeEvent(payload(ev, ToggleChangeEventData))
  of 0xf: self.handleRawInputEvent(payload(ev, RawInputScreenEventData))
  of 0x10: self.handleSliderChangeEvent(payload(ev, SliderChangeEventData))
  of 0x11: self.handleAnimationEvent(payload(ev, AnimationEventData))
  else: 0'u32

proc handleEvent(self: ScreenController, ev: var ScreenEvent): uint32 {.impl: "screencontroller_handleEvent".} =
  var r = 0'u32
  for c in self.subControllers:
    r = r or c.handleEvent(ev)
    if (r and 8) != 0:
      return r
  r or self.handleEventImpl(ev)

proc handleGameEventNotification(self: ScreenController, notification: UiGameEventNotification) {.impl: "screencontroller_handleGameEventNotification".} =
  for c in self.subControllers:
    c.handleGameEventNotification(notification)

proc tick(self: ScreenController): uint32 {.impl: "screencontroller_tick".} =
  for c in self.subControllers:
    result = result or c.tick()

proc addStaticScreenVarsToSubcontrollers(self: ScreenController, vars: var JsonValue) {.impl: "screencontroller_addStaticScreenVarsToSubcontrollers".} =
  for c in self.subControllers:
    c.addStaticScreenVars(vars)

proc `bind`(self: ScreenController, collectionName: string, collectionNameHash: uint32, collectionIndex: int32, bindingName: string, bindingNameHash: uint32, propertyName: string, bag: UIPropertyBag): bool {.impl: "screencontroller_bind".} =
  let key = bindingNameHash xor collectionNameHash
  if key in self.collectionBinds:
    let f = self.collectionBinds.getOrDefault(key)
    f(collectionIndex, propertyName, bag)
    return true
  if bindingNameHash in self.anyCollectionBinds:
    let f = self.anyCollectionBinds.getOrDefault(bindingNameHash)
    f(collectionName, collectionIndex, propertyName, bag)
    return true
  for c in self.subControllers:
    if c.`bind`(collectionName, collectionNameHash, collectionIndex, bindingName, bindingNameHash, propertyName, bag):
      result = true

proc `bind`(self: ScreenController, bindingName: string, bindingNameHash: uint32, propertyName: string, bag: UIPropertyBag): bool {.impl: "screencontroller_bindV2".} =
  if bindingNameHash in self.globalBinds:
    let f = self.globalBinds.getOrDefault(bindingNameHash)
    f(propertyName, bag)
    return true
  for c in self.subControllers:
    if c.`bind`(bindingName, bindingNameHash, propertyName, bag):
      result = true

proc getNameRegistry(self: ScreenController): ptr NameRegistry {.impl: "screencontroller_getNameRegistry".} =
  self.nameRegistry

proc registerSubController(self: ScreenController, controller: ScreenController) {.impl: "screencontroller_registerSubController".} =
  self.subControllers.add controller

proc setViewCommand(self: ScreenController, command: var ScreenViewCommand) {.impl: "screencontroller_setViewCommand".} =
  for c in self.subControllers:
    c.setViewCommand(command)

proc addStaticScreenVars(self: ScreenController, vars: var JsonValue) {.impl: "screencontroller_addStaticScreenVars".} =
  for c in self.subControllers:
    c.addStaticScreenVars(vars)

proc leaveScreen(self: ScreenController) {.impl: "screencontroller_leaveScreen".} =
  discard

proc registerGenericButtonUpEventHandler(self: ScreenController, handler: proc (a0: var ScreenEvent): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerGenericButtonUpEventHandler".} =
  self.genericButtonUpEventHandler = handler

proc registerButtonEventHandler(self: ScreenController, buttonId: int16, state: ButtonState, requirement: ScreenControllerPreviousButtonStateRequirement, handler: proc (a0: UIPropertyBag): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerButtonEventHandler".} =
  self.buttonEventHandlers.mgetOrPut((buttonId, uint8(int32(state) and 0xff)), @[]).add (requirement, handler)

proc registerButtonClickHandler(self: ScreenController, buttonId: int16, handler: proc (a0: UIPropertyBag): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerButtonClickHandler".} =
  self.registerButtonEventHandler(buttonId, ButtonState(0), ButtonState(1), handler)

proc registerButtonEventHandler(self: ScreenController, buttonId: int16, state: ButtonState, previousState: ButtonState, handler: proc (a0: UIPropertyBag): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerButtonEventHandlerV2".} =
  var requirement = 0'i32
  if int32(previousState) == 1:
    requirement = 1
  elif int32(previousState) == 0:
    requirement = 2
  self.registerButtonEventHandler(buttonId, state, ScreenControllerPreviousButtonStateRequirement(requirement), handler)

proc registerButtonEventHandler(self: ScreenController, buttonIds: seq[int16], state: ButtonState, requirement: ScreenControllerPreviousButtonStateRequirement, handler: proc (a0: UIPropertyBag): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerButtonEventHandlerV3".} =
  for id in buttonIds:
    self.registerButtonEventHandler(id, state, requirement, handler)

proc registerRawInputEventHandler(self: ScreenController, handler: proc (a0: var RawInputScreenEventData): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerRawInputEventHandler".} =
  self.rawInputEventHandler = handler

proc registerFocusMovedEventHandler(self: ScreenController, handler: proc (a0: var FocusMoveScreenEventData): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerFocusMovedEventHandler".} =
  self.focusMovedEventHandlers.add handler

proc registerInputModechangedEventHandler(self: ScreenController, handler: proc (a0: var InputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerInputModechangedEventHandler".} =
  self.inputModeChangedEventHandlers.add handler

proc registerHoloInputModeChangedEventHandler(self: ScreenController, handler: proc (a0: var HoloInputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerHoloInputModeChangedEventHandler".} =
  self.holoInputModeChangedEventHandlers.add handler

proc registerPointerHeldEventHandler(self: ScreenController, handler: proc (a0: var PointerHeldScreenEventData): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerPointerHeldEventHandler".} =
  self.pointerHeldEventHandlers.add handler

proc registerTextEventHandler(self: ScreenController, handler: proc (a0: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerTextEventHandler".} =
  if -1'i16 notin self.textEditEventHandlers:
    self.textEditEventHandlers[-1'i16] = @[(false, handler)]

proc registerTextEditChangedEventHandler(self: ScreenController, textEditId: int16, handler: proc (a0: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerTextEditChangedEventHandler".} =
  self.textEditEventHandlers.mgetOrPut(textEditId, @[]).add (false, handler)

proc registerTextEditFinishedEventHandler(self: ScreenController, textEditId: int16, handler: proc (a0: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerTextEditFinishedEventHandler".} =
  self.textEditEventHandlers.mgetOrPut(textEditId, @[]).add (true, handler)

proc registerToggleChangeEventHandler(self: ScreenController, toggleId: int16, handler: proc (a0: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerToggleChangeEventHandler".} =
  self.toggleChangeEventHandlers.mgetOrPut(toggleId, @[]).add handler

proc registerSliderChangedEventHandler(self: ScreenController, sliderId: int16, handler: proc (a0: int32, a1: float32): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerSliderChangedEventHandler".} =
  self.sliderEventHandlers.mgetOrPut(sliderId, @[]).add (false, handler)

proc registerSliderFinishedEventHandler(self: ScreenController, sliderId: int16, handler: proc (a0: int32, a1: float32): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerSliderFinishedEventHandler".} =
  self.sliderEventHandlers.mgetOrPut(sliderId, @[]).add (true, handler)

proc registerAnimationEventHandler(self: ScreenController, animationId: int16, handler: proc (): UiViewRequest {.closure, raises: [].}) {.impl: "screencontroller_registerAnimationEventHandler".} =
  self.animationEventHandlers.mgetOrPut(animationId, @[]).add handler

proc bindString(self: ScreenController, name: StringHash, getter: proc (): string {.closure, raises: [].}, condition: proc (): bool {.closure, raises: [].}) {.impl: "screencontroller_bindString".} =
  let binder = proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition():
      setBagString(bag, name, getter())
  if name.hash notin self.globalBinds:
    self.globalBinds[name.hash] = binder

proc bindBool(self: ScreenController, name: StringHash, getter: proc (): bool {.closure, raises: [].}, condition: proc (): bool {.closure, raises: [].}) {.impl: "screencontroller_bindBool".} =
  let binder = proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition():
      setBagBool(bag, name, getter())
  if name.hash notin self.globalBinds:
    self.globalBinds[name.hash] = binder

proc bindInt(self: ScreenController, name: StringHash, getter: proc (): int32 {.closure, raises: [].}, condition: proc (): bool {.closure, raises: [].}) {.impl: "screencontroller_bindInt".} =
  let binder = proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition():
      setBagInt(bag, name, getter())
  if name.hash notin self.globalBinds:
    self.globalBinds[name.hash] = binder

proc bindFloat(self: ScreenController, name: StringHash, getter: proc (): float32 {.closure, raises: [].}, condition: proc (): bool {.closure, raises: [].}) {.impl: "screencontroller_bindFloat".} =
  let binder = proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition():
      setBagFloat(bag, name, getter())
  if name.hash notin self.globalBinds:
    self.globalBinds[name.hash] = binder

proc bindGridSize(self: ScreenController, name: StringHash, getter: proc (): (int32, int32) {.closure, raises: [].}, condition: proc (): bool {.closure, raises: [].}) {.impl: "screencontroller_bindGridSize".} =
  let binder = proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition():
      let size = getter(); bag.set(name, GlmIVec2(x: size[0], y: size[1]))
  if name.hash notin self.globalBinds:
    self.globalBinds[name.hash] = binder

proc bindColor(self: ScreenController, name: StringHash, getter: proc (): Color {.closure, raises: [].}, condition: proc (): bool {.closure, raises: [].}) {.impl: "screencontroller_bindColor".} =
  let binder = proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition():
      bag.set(name, getter())
  if name.hash notin self.globalBinds:
    self.globalBinds[name.hash] = binder

proc bindColorForCollection(self: ScreenController, collection: StringHash, name: StringHash, getter: proc (a0: int32): Color {.closure, raises: [].}, condition: proc (a0: int32): bool {.closure, raises: [].}) {.impl: "screencontroller_bindColorForCollection".} =
  let binder = proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition(index):
      bag.set(name, getter(index))
  let key = name.hash xor collection.hash
  if key notin self.collectionBinds:
    self.collectionBinds[key] = binder

proc bindStringForCollection(self: ScreenController, collection: StringHash, name: StringHash, getter: proc (a0: int32): string {.closure, raises: [].}, condition: proc (a0: int32): bool {.closure, raises: [].}) {.impl: "screencontroller_bindStringForCollection".} =
  let binder = proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition(index):
      setBagString(bag, name, getter(index))
  let key = name.hash xor collection.hash
  if key notin self.collectionBinds:
    self.collectionBinds[key] = binder

proc bindBoolForCollection(self: ScreenController, collection: StringHash, name: StringHash, getter: proc (a0: int32): bool {.closure, raises: [].}, condition: proc (a0: int32): bool {.closure, raises: [].}) {.impl: "screencontroller_bindBoolForCollection".} =
  let binder = proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition(index):
      setBagBool(bag, name, getter(index))
  let key = name.hash xor collection.hash
  if key notin self.collectionBinds:
    self.collectionBinds[key] = binder

proc bindFloatForCollection(self: ScreenController, collection: StringHash, name: StringHash, getter: proc (a0: int32): float32 {.closure, raises: [].}, condition: proc (a0: int32): bool {.closure, raises: [].}) {.impl: "screencontroller_bindFloatForCollection".} =
  let binder = proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    setBagFloat(bag, name, getter(index))
  let key = name.hash xor collection.hash
  if key notin self.collectionBinds:
    self.collectionBinds[key] = binder

proc bindIntForCollection(self: ScreenController, collection: StringHash, name: StringHash, getter: proc (a0: int32): int32 {.closure, raises: [].}, condition: proc (a0: int32): bool {.closure, raises: [].}) {.impl: "screencontroller_bindIntForCollection".} =
  let binder = proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    if condition(index):
      setBagInt(bag, name, getter(index))
  let key = name.hash xor collection.hash
  if key notin self.collectionBinds:
    self.collectionBinds[key] = binder

proc bindStringForAnyCollection(self: ScreenController, name: StringHash, getter: proc (a0: string, a1: int32): string {.closure, raises: [].}) {.impl: "screencontroller_bindStringForAnyCollection".} =
  let binder = proc (collectionName: string, index: int32, bindingName: string, bag: UIPropertyBag) {.closure, raises: [].} =
    setBagString(bag, bindingName, getter(collectionName, index))
  if name.hash notin self.anyCollectionBinds:
    self.anyCollectionBinds[name.hash] = binder

proc bindBoolForAnyCollection(self: ScreenController, name: StringHash, getter: proc (a0: string, a1: int32): bool {.closure, raises: [].}) {.impl: "screencontroller_bindBoolForAnyCollection".} =
  let binder = proc (collectionName: string, index: int32, bindingName: string, bag: UIPropertyBag) {.closure, raises: [].} =
    setBagBool(bag, bindingName, getter(collectionName, index))
  if name.hash notin self.anyCollectionBinds:
    self.anyCollectionBinds[name.hash] = binder

proc bindIntForAnyCollection(self: ScreenController, name: StringHash, getter: proc (a0: string, a1: int32): int32 {.closure, raises: [].}) {.impl: "screencontroller_bindIntForAnyCollection".} =
  let binder = proc (collectionName: string, index: int32, bindingName: string, bag: UIPropertyBag) {.closure, raises: [].} =
    setBagInt(bag, bindingName, getter(collectionName, index))
  if name.hash notin self.anyCollectionBinds:
    self.anyCollectionBinds[name.hash] = binder

proc bindFloatForAnyCollection(self: ScreenController, name: StringHash, getter: proc (a0: string, a1: int32): float32 {.closure, raises: [].}) {.impl: "screencontroller_bindFloatForAnyCollection".} =
  let binder = proc (collectionName: string, index: int32, bindingName: string, bag: UIPropertyBag) {.closure, raises: [].} =
    setBagFloat(bag, bindingName, getter(collectionName, index))
  if name.hash notin self.anyCollectionBinds:
    self.anyCollectionBinds[name.hash] = binder

proc bindForGlobal(self: ScreenController, name: StringHash, binder: proc (a0: string, a1: UIPropertyBag) {.closure, raises: [].}) {.impl: "screencontroller_bindForGlobal".} =
  if name.hash notin self.globalBinds:
    self.globalBinds[name.hash] = binder

proc bindForCollection(self: ScreenController, collection: StringHash, name: StringHash, binder: proc (a0: int32, a1: string, a2: UIPropertyBag) {.closure, raises: [].}) {.impl: "screencontroller_bindForCollection".} =
  let key = name.hash xor collection.hash
  if key notin self.collectionBinds:
    self.collectionBinds[key] = binder

proc call(self: ScreenControllerButtonEventCallbackKeyHasher, key: (int16, ButtonState)): uint32 {.impl: "screencontroller_call".} =
  cast[uint32](int32(cast[int8](int32(key[1]) and 0xff)) xor int32(key[0]))

proc handleFocusMoveEvent(self: ScreenController, data: var FocusMoveScreenEventData): uint32 {.impl: "screencontroller_handleFocusMoveEvent".} =
  for h in self.focusMovedEventHandlers:
    result = result or uint32(h(data))

proc handleButtonEvent(self: ScreenController, ev: var ScreenEvent): uint32 {.impl: "screencontroller_handleButtonEvent".} =
  let id = cast[ptr int16](addr ev.data[0])[]
  let previous = ev.data[4]
  let state = ev.data[5]

  let bag = cast[UIPropertyBag](cast[ptr pointer](addr ev.data[8])[])
  if state == 0 and self.genericButtonUpEventHandler != nil:
    result = uint32(self.genericButtonUpEventHandler(ev))
  let key = (id, state)
  if key notin self.buttonEventHandlers:
    return
  let mask = if previous == 0: 0x0d'u32 elif previous == 1: 0x13'u32 else: 0x19'u32
  for (requirement, h) in self.buttonEventHandlers.getOrDefault(key):
    let r = cast[uint32](int32(requirement))
    if r < 5 and ((mask shr r) and 1) != 0:
      result = result or uint32(h(bag))

proc handlePointerHeldEvent(self: ScreenController, data: var PointerHeldScreenEventData): uint32 {.impl: "screencontroller_handlePointerHeldEvent".} =
  for h in self.pointerHeldEventHandlers:
    result = result or uint32(h(data))

proc handleInputModeChangedEvent(self: ScreenController, data: var InputModeChangeScreenEventData): uint32 {.impl: "screencontroller_handleInputModeChangedEvent".} =
  for h in self.inputModeChangedEventHandlers:
    result = result or uint32(h(data))

proc handleHoloInputModeChangedEvent(self: ScreenController, data: var HoloInputModeChangeScreenEventData): uint32 {.impl: "screencontroller_handleHoloInputModeChangedEvent".} =
  for h in self.holoInputModeChangedEventHandlers:
    result = result or uint32(h(data))

proc handleTextEditEvent(self: ScreenController, data: var TextEditScreenEventData): uint32 {.impl: "screencontroller_handleTextEditEvent".} =
  for (finishedOnly, h) in self.textEditEventHandlers.getOrDefault(data.id):
    if data.finished or not finishedOnly:
      result = result or uint32(h(data, data.unk4))

proc handleToggleChangeEvent(self: ScreenController, data: var ToggleChangeEventData): uint32 {.impl: "screencontroller_handleToggleChangeEvent".} =
  for h in self.toggleChangeEventHandlers.getOrDefault(data.id):
    result = result or uint32(h(data))

proc handleSliderChangeEvent(self: ScreenController, data: var SliderChangeEventData): uint32 {.impl: "screencontroller_handleSliderChangeEvent".} =
  for (finishedOnly, h) in self.sliderEventHandlers.getOrDefault(data.id):
    if data.finished or not finishedOnly:
      result = result or uint32(h(data.index, data.value))

proc handleAnimationEvent(self: ScreenController, data: var AnimationEventData): uint32 {.impl: "screencontroller_handleAnimationEvent".} =
  for h in self.animationEventHandlers.getOrDefault(data.id):
    result = result or uint32(h())

proc handleRawInputEvent(self: ScreenController, data: var RawInputScreenEventData): uint32 {.impl: "screencontroller_handleRawInputEvent".} =
  if self.rawInputEventHandler == nil:
    return 0
  uint32(self.rawInputEventHandler(data))

proc tryExit(self: ScreenController): uint32 {.impl: "screencontroller_tryExit".} =
  8

proc onDictationEvent(self: ScreenController, text: string) {.impl: "screencontroller_onDictationEvent".} =
  discard

proc setSuspendInput(self: ScreenController, suspend: bool) {.impl: "screencontroller_setSuspendInput".} =
  discard

proc getAdditionalScreenInfo(self: ScreenController): string {.impl: "screencontroller_getAdditionalScreenInfo".} =
  ""
