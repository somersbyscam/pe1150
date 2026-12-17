import api
import ui/controllers/controlbindings

proc construct(self: ControlsSettingsScreenController, model: MinecraftScreenModel) {.impl: "controlssettingsscreencontroller_construct".} =
  construct(SettingsScreenControllerBase(self), model)
  self.gamepadLayout = model.getGamepadRemappingLayout(AppPlatform.singleton().getControllerType())
  self.keyboardLayout = model.getKeyboardRemappingLayout()
  self.gamepadBindings = @[]
  self.keyboardBindings = @[]
  self.registerControllerCallbacks()
  self.generateBindingInfo(self.gamepadBindings, self.gamepadLayout)
  self.generateBindingInfo(self.keyboardBindings, self.keyboardLayout)
  self.registerBinds()
  self.registerEvents()
  self.setExitBehavior(ScreenExitBehavior(3))

proc prepareBindings(self: ControlsSettingsScreenController) {.impl: "controlssettingsscreencontroller_prepareBindings".} =
  self.generateBindingInfo(self.gamepadBindings, self.gamepadLayout)
  self.generateBindingInfo(self.keyboardBindings, self.keyboardLayout)

proc registerBinds(self: ControlsSettingsScreenController) {.impl: "controlssettingsscreencontroller_registerBinds".} =
  let self {.cursor.} = self
  self.bindGridSize(bindingHash("#keyboard_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    self.getBindingGridDimension(self.keyboardBindings), bindAlways)
  self.bindStringForCollection(bindingHash("keyboard_collection"), bindingHash("#keymapping_name"), proc (index: int32): string {.closure, raises: [].} =
    self.keyboardBindings[index].action, bindAlwaysAt)
  self.bindStringForCollection(bindingHash("keyboard_collection"), bindingHash("#binding_button_text"), proc (index: int32): string {.closure, raises: [].} =
    self.getBindingText(self.keyboardBindings, index, self.keyboardLayout), bindAlwaysAt)
  self.bindGridSize(bindingHash("#gamepad_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    self.getBindingGridDimension(self.gamepadBindings), bindAlways)
  self.bindStringForCollection(bindingHash("gamepad_collection"), bindingHash("#keymapping_name"), proc (index: int32): string {.closure, raises: [].} =
    self.gamepadBindings[index].action, bindAlwaysAt)
  self.bindStringForCollection(bindingHash("gamepad_collection"), bindingHash("#binding_button_text"), proc (index: int32): string {.closure, raises: [].} =
    self.getBindingText(self.gamepadBindings, index, self.gamepadLayout), bindAlwaysAt)

proc registerEvents(self: ControlsSettingsScreenController) {.impl: "controlssettingsscreencontroller_registerEvents".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.binding_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.handleBindingButtonEvent(bag)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.reset_binding")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.handleResetBinding(bag)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.reset_keyboard_bindings")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.resetAllBindingsToDefault(self.keyboardBindings, self.keyboardLayout)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.reset_gamepad_bindings")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.resetAllBindingsToDefault(self.gamepadBindings, self.gamepadLayout)
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("navigation_tab")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handleToggleChanging()))
  self.registerRawInputEventHandler(proc (data: var RawInputScreenEventData): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.bindRawInputEvent(data)))

proc destruct(self: ControlsSettingsScreenController) {.impl: "controlssettingsscreencontroller_destruct".} =
  SettingsScreenControllerBase_destruct(self)

proc registerControllerCallbacks(self: ControlsSettingsScreenController) {.impl: "controlssettingsscreencontroller_registerControllerCallbacks".} =
  let self {.cursor.} = self
  let format = SettingsScreenControllerBase.defaultOptionFormat
  let labeller = SettingsScreenControllerBase.defaultProgressSliderOptionLabeller
  self.setUpCallbacksForFloatInputOption(OptionID(135), InputMode(1), "keyboard_mouse_sensitivity")
  self.setUpCallbacksForFloatOption(OptionID(85), "vr_ui_mouse_sensitivity", format, labeller, false)
  self.setUpCallbacksForBooleanInputOption(OptionID(136), InputMode(1), "keyboard_mouse_invert_y_axis")
  self.setUpCallbacksForBooleanInputOption(OptionID(137), InputMode(1), "keyboard_mouse_autojump")
  self.setUpCallbacksForBooleanInputOption(OptionID.autoSprint, InputMode.mouse, "keyboard_mouse_autosprint")
  self.setUpCallbacksForBooleanInputOption(OptionID(139), InputMode(1), "keyboard_mouse_toggle_crouch")
  self.setUpCallbacksForFloatInputOption(OptionID(135), InputMode(3), "controller_sensitivity")
  self.setUpCallbacksForFloatOption(OptionID(46), "vr_sensitivity", format, labeller, false)
  self.setUpCallbacksForFloatOption(OptionID(74), "vr_roll_turn_sensitivity", format, labeller, false)
  self.bindBool(bindingHash("#vr_roll_turn_sensitivity_visible"), proc (): bool {.closure, raises: [].} =
    if not self.model.getOptions().getVRRollTurning():
      return false
    if self.model.isHolographic():
      return true
    self.model.isVRMode(), bindAlways)
  self.setUpCallbacksForBooleanInputOption(OptionID(136), InputMode(3), "controller_invert_y_axis")
  self.setUpCallbacksForBooleanInputOption(OptionID(137), InputMode(3), "controller_autojump")
  self.setUpCallbacksForBooleanInputOption(OptionID.autoSprint, InputMode.gamePad, "controller_autosprint")
  self.setUpCallbacksForBooleanOption(OptionID(55), "vr_autojump", false)
  self.setUpCallbacksForBooleanInputOption(OptionID(139), InputMode(3), "controller_toggle_crouch")
  self.setUpCallbacksForBooleanInputOption(OptionID(138), InputMode(3), "controller_vibration")
  self.setUpCallbacksForFloatInputOption(OptionID(135), InputMode(2), "touch_sensitivity")
  self.setUpCallbacksForBooleanInputOption(OptionID(136), InputMode(2), "touch_invert_y_axis")
  self.setUpCallbacksForBooleanInputOption(OptionID(137), InputMode(2), "touch_autojump")
  self.setUpCallbacksForBooleanInputOption(OptionID.autoSprint, InputMode.touch, "touch_autosprint")
  self.setUpCallbacksForBooleanInputOption(OptionID(139), InputMode(2), "touch_toggle_crouch")
  self.setUpCallbacksForBooleanInputOption(OptionID(138), InputMode(2), "touch_vibration")
  self.setUpCallbacksForBooleanOption(OptionID(18), "split_controls", false)
  self.setUpCallbacksForBooleanOption(OptionID(17), "left_handed", false)
  self.setUpCallbacksForBooleanOption(OptionID(19), "swap_jump_and_sneak", false)
  self.setUpCallbacksForFloatOption(OptionID(3), "button_size", format, labeller, false)

proc setUpCallbacksForFloatInputOption(self: ControlsSettingsScreenController, option: OptionID, inputMode: InputMode, name: string) {.impl: "controlssettingsscreencontroller_setUpCallbacksForFloatInputOption".} =
  discard self.model.getOptions()
  let opt = Options.mOptions[option]
  self.setUpCallbacksForFloatOption(name, "#" & name, "#" & name & "_enabled", "#" & name & "_slider_label", opt.getCaptionId(),
    proc (): bool {.closure, raises: [].} = opt.canModify(),
    proc (): float32 {.closure, raises: [].} = opt.getFloat(inputMode),
    proc (value: float32) {.closure, raises: [].} = opt.set(inputMode, value),
    proc (): float32 {.closure, raises: [].} = opt.getFloatMin(),
    proc (): float32 {.closure, raises: [].} = opt.getFloatMax(),
    SettingsScreenControllerBase.defaultOptionFormat,
    SettingsScreenControllerBase.defaultProgressSliderOptionLabeller)

proc setUpCallbacksForBooleanInputOption(self: ControlsSettingsScreenController, option: OptionID, inputMode: InputMode, name: string) {.impl: "controlssettingsscreencontroller_setUpCallbacksForBooleanInputOption".} =
  discard self.model.getOptions()
  let opt = Options.mOptions[option]
  self.setUpCallbacksForBooleanOption(name, "#" & name, "#" & name & "_enabled",
    proc (): bool {.closure, raises: [].} = opt.canModify(),
    proc (): bool {.closure, raises: [].} = opt.getBool(inputMode),
    proc (value: bool) {.closure, raises: [].} = opt.set(inputMode, value))

proc onTerminate(self: ControlsSettingsScreenController) {.impl: "controlssettingsscreencontroller_onTerminate".} =
  self.model.rebindKeys()

proc generateBindingInfo(self: ControlsSettingsScreenController, bindings: var seq[ControlsSettingsScreenControllerBindingInfo], layout: RemappingLayout) {.impl: "controlssettingsscreencontroller_generateBindingInfo".} =
  bindings.setLen(0)
  let count = cast[uint32](layout.getNumKeymappings())
  var info: ControlsSettingsScreenControllerBindingInfo
  var i = 0'u32
  while i < count:
    let mapping = layout.getKeymappingByIndex(i)
    info.action = mapping[].getAction()
    info.keys = mapping[].getKeys()
    info.unk10 = false
    bindings.add info
    i = i + 1

proc getBindingGridDimension(self: ControlsSettingsScreenController, bindings: var seq[ControlsSettingsScreenControllerBindingInfo]): (int32, int32) {.impl: "controlssettingsscreencontroller_getBindingGridDimension".} =
  (int32(ord(bindings.len != 0)), int32(bindings.len))

proc getActionText(self: ControlsSettingsScreenController, bindings: var seq[ControlsSettingsScreenControllerBindingInfo], index: int32): string {.impl: "controlssettingsscreencontroller_getActionText".} =
  bindings[index].action

proc keyName(bindings: var seq[ControlsSettingsScreenControllerBindingInfo], index: int32, layout: RemappingLayout, key: int32): string {.raises: [].} =
  result = layout.getMappedKeyName(key)
  if bindings[index].unk10:
    let text = ControlsSettingsScreenController.activeBindingPrefix & result & ControlsSettingsScreenController.activeBindingSuffix
    result = I18n.get("controllerLayoutScreen.activeBindingNameFormat", @[text])

proc getBindingText(self: ControlsSettingsScreenController, bindings: var seq[ControlsSettingsScreenControllerBindingInfo], index: int32, layout: RemappingLayout): string {.impl: "controlssettingsscreencontroller_getBindingText".} =
  result = keyName(bindings, index, layout, bindings[index].keys[0])
  var i = 1
  while i < bindings[index].keys.len:
    result.add(", " & keyName(bindings, index, layout, bindings[index].keys[i]))
    i = i + 1

proc handleToggleChanging(self: ControlsSettingsScreenController): uint32 {.impl: "controlssettingsscreencontroller_handleToggleChanging".} =
  if self.model.isInputModeGamepad():
    self.generateBindingInfo(self.gamepadBindings, self.gamepadLayout)
  else:
    self.generateBindingInfo(self.keyboardBindings, self.keyboardLayout)
  self.model.setInputBindingMode(InputBindingMode(0))
  0

proc setInputBindingMode(self: ControlsSettingsScreenController, mode: InputBindingMode) {.impl: "controlssettingsscreencontroller_setInputBindingMode".} =
  self.model.setInputBindingMode(mode)

proc handleBindingButtonEvent(self: ControlsSettingsScreenController, bag: UIPropertyBag): uint32 {.impl: "controlssettingsscreencontroller_handleBindingButtonEvent".} =
  self.activeBindingIndex = bag.propInt("#collection_index", -1)
  let name = bag.propString("#collection_name", "")
  var mode = 1'i32
  if name != "keyboard_collection":
    mode = if name == "gamepad_collection": 2'i32 else: 0'i32
  if mode == 2:
    self.gamepadBindings[self.activeBindingIndex].unk10 = true
  else:
    self.keyboardBindings[self.activeBindingIndex].unk10 = true
  self.model.setInputBindingMode(InputBindingMode(mode))
  1

proc getBindingTypeByCollectionName(self: ControlsSettingsScreenController, collectionName: string): int32 {.impl: "controlssettingsscreencontroller_getBindingTypeByCollectionName".} =
  if collectionName == "keyboard_collection": 1'i32
  elif collectionName == "gamepad_collection": 2'i32
  else: 0'i32

proc updateAsActiveBindingText(self: ControlsSettingsScreenController, mode: InputBindingMode) {.impl: "controlssettingsscreencontroller_updateAsActiveBindingText".} =
  if int32(mode) == 2:
    self.gamepadBindings[self.activeBindingIndex].unk10 = true
  else:
    self.keyboardBindings[self.activeBindingIndex].unk10 = true

proc bindRawInputEvent(self: ControlsSettingsScreenController, data: var RawInputScreenEventData): uint32 {.impl: "controlssettingsscreencontroller_bindRawInputEvent".} =
  if data.state != 1'u8:
    return 0
  if self.model.isInputModeMouse():
    self.handleKeyboardRawInputEvent(data)
  elif self.model.isInputModeGamepad() and (self.handleGamepadRawInputEvent(data) and 0xff'u32) == 0:
    return 1
  self.model.setInputBindingMode(InputBindingMode(0))
  1

proc handleKeyboardRawInputEvent(self: ControlsSettingsScreenController, data: var RawInputScreenEventData) {.impl: "controlssettingsscreencontroller_handleKeyboardRawInputEvent".} =
  let layout = self.keyboardLayout
  if rawInputFields(data).key == 0x1b:
    layout.unassignKeyAtIndex(cast[uint32](self.activeBindingIndex))
  else:
    self.mapRawInputToLayout(layout, self.activeBindingIndex, data)
  self.handleDuplicates(self.keyboardLayout)
  self.generateBindingInfo(self.keyboardBindings, self.keyboardLayout)

proc handleGamepadRawInputEvent(self: ControlsSettingsScreenController, data: var RawInputScreenEventData): uint32 {.impl: "controlssettingsscreencontroller_handleGamepadRawInputEvent".} =
  if not rawInputFields(data).mapped:
    return 0
  self.mapRawInputToLayout(self.gamepadLayout, self.activeBindingIndex, data)
  self.handleDuplicates(self.gamepadLayout)
  self.generateBindingInfo(self.gamepadBindings, self.gamepadLayout)
  1

proc mapRawInputToLayout(self: ControlsSettingsScreenController, layout: RemappingLayout, index: int32, data: var RawInputScreenEventData) {.impl: "controlssettingsscreencontroller_mapRawInputToLayout".} =
  let mapping = layout.getKeymappingByIndex(cast[uint32](index))
  let fields = rawInputFields(data)
  layout.setMappingWithRawInput(mapping[].getAction(), fields.key, RawInputType(int32(fields.kind)))

proc resetAllBindingsToDefault(self: ControlsSettingsScreenController, bindings: var seq[ControlsSettingsScreenControllerBindingInfo], layout: RemappingLayout): uint32 {.impl: "controlssettingsscreencontroller_resetAllBindingsToDefault".} =
  var data = ModalScreenData()
  data.message = "controllerLayoutScreen.confirmation.reset"
  data.title = "controllerLayoutScreen.resetAllBindings"
  data.firstButton = "options.continue"
  data.secondButton = "controllerLayoutScreen.cancel"
  let w = weak(MinecraftScreenController(self))
  let target = addr bindings
  self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} =
    let controller = ControlsSettingsScreenController(w.lock())
    if controller != nil and accepted:
      layout.resetToDefaultMapping()
      controller.generateBindingInfo(target[], layout))
  1

proc handleResetBinding(self: ControlsSettingsScreenController, bag: UIPropertyBag): uint32 {.impl: "controlssettingsscreencontroller_handleResetBinding".} =
  self.activeBindingIndex = bag.propInt("#collection_index", -1)
  let name = bag.propString("#collection_name", "")
  if name == "keyboard_collection":
    self.resetKeyAtIndex(self.keyboardBindings, self.keyboardLayout, self.activeBindingIndex)
  else:
    self.resetKeyAtIndex(self.gamepadBindings, self.gamepadLayout, self.activeBindingIndex)
  1

proc resetKeyAtIndex(self: ControlsSettingsScreenController, bindings: var seq[ControlsSettingsScreenControllerBindingInfo], layout: RemappingLayout, index: int32) {.impl: "controlssettingsscreencontroller_resetKeyAtIndex".} =
  layout.defaultKeyAtIndex(cast[uint32](index))
  self.handleDuplicates(layout)
  self.generateBindingInfo(bindings, layout)

proc handleDuplicates(self: ControlsSettingsScreenController, layout: RemappingLayout) {.impl: "controlssettingsscreencontroller_handleDuplicates".} =
  let duplicates = layout.generateIndicesOfDuplicates()
  for duplicate in duplicates:
    if duplicate.index != self.activeBindingIndex:
      layout.unassignKey(duplicate)

proc canExit(self: ControlsSettingsScreenController): bool {.impl: "controlssettingsscreencontroller_canExit".} =
  self.model.setInputBindingMode(InputBindingMode(0))
  true

proc unBindKeyAtIndex(self: ControlsSettingsScreenController, layout: RemappingLayout, index: int32) {.impl: "controlssettingsscreencontroller_unBindKeyAtIndex".} =
  layout.unassignKeyAtIndex(cast[uint32](index))

proc construct(self: var ControlsSettingsScreenControllerBindingInfo, other: ControlsSettingsScreenControllerBindingInfo) {.impl: "controlssettingsscreencontroller_constructV2".} =
  self.action = other.action
  self.keys = other.keys
  self.unk10 = other.unk10
