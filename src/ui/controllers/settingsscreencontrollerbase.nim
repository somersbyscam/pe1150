import api
import gamemath
import ui/controllers/containerevents

staticinit 335:

  SettingsScreenControllerBase.defaultProgressSliderOptionLabeller = proc (a0: string, a1: float32, a2: bool): string {.closure, raises: [].} =
    let text = if a2: $ftoi(a1) else: Util.toString(a1)
    I18n.get(a0, @[text])

proc construct(self: SettingsScreenControllerBase, model: MinecraftScreenModel) {.impl: "settingsscreencontrollerbase_construct".} =
  construct(MinecraftScreenController(self), model)

proc destruct(self: SettingsScreenControllerBase) {.impl: "settingsscreencontrollerbase_destruct".} =
  self.dropdownStates.clear()
  self.sliderProgressValues.clear()
  self.stepSliderValues.clear()
  MinecraftScreenController_destruct(self)

proc setupCallbacksForStringOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: proc (a0: string): bool {.closure, raises: [].}, a3: proc (a0: string): bool {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setupCallbacksForStringOption".} =
  self.setupCallbacksForStringOption(a0, a1, "#" & a1, "#" & a1 & "_enabled", a2, a3)

proc setupCallbacksForStringOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: string, a3: string, a4: proc (a0: string): bool {.closure, raises: [].}, a5: proc (a0: string): bool {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setupCallbacksForStringOptionV2".} =
  discard self.model.getOptions()
  let option = Options.mOptions[a0]
  self.setupCallbacksForStringOption(a1, a2, a3,
    proc (): bool {.closure, raises: [].} = option.canModify(),
    proc (): string {.closure, raises: [].} = option.getString(),
    proc (value: string) {.closure, raises: [].} = StringOption(option).set(value),
    a4, a5)

proc setupCallbacksForStringOption(self: SettingsScreenControllerBase, a0: string, a1: string, a2: string, a3: proc (): bool {.closure, raises: [].}, a4: proc (): string {.closure, raises: [].}, a5: proc (a0: string) {.closure, raises: [].}, a6: proc (a0: string): bool {.closure, raises: [].}, a7: proc (a0: string): bool {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setupCallbacksForStringOptionV3".} =
  self.bindString(initStringHash(a1), proc (): string {.closure, raises: [].} = a4(), always)
  if a2.len != 0 and a3 != nil:
    self.bindBool(initStringHash(a2), proc (): bool {.closure, raises: [].} = a3(), always)
  self.registerTextEditChangedEventHandler(int16(self.getNameId(a0)), proc (data: var TextEditScreenEventData, x: int32): UiViewRequest {.closure, raises: [].} =
    let value = bagTextEditValue(cast[UIPropertyBag](data.properties))
    if a6 != nil and not a6(value):
      return UiViewRequest(1)
    if a3 != nil and not a3():
      return UiViewRequest(1)
    a5(value)
    UiViewRequest(1))
  self.registerTextEditFinishedEventHandler(int16(self.getNameId(a0)), proc (data: var TextEditScreenEventData, x: int32): UiViewRequest {.closure, raises: [].} =
    let value = bagTextEditValue(cast[UIPropertyBag](data.properties))
    if a7 != nil and not a7(value):
      return UiViewRequest(1)
    if a3 != nil and not a3():
      return UiViewRequest(1)
    a5(value)
    UiViewRequest(1))

proc setUpCallbacksForBooleanOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: bool) {.impl: "settingsscreencontrollerbase_setUpCallbacksForBooleanOption".} =
  let self {.cursor.} = self
  if not a2:
    self.setUpCallbacksForBooleanOption(a0, a1, "#" & a1, "#" & a1 & "_enabled")
    return
  discard self.model.getPrimaryUserOptions()
  let option = Options.mOptions[a0]
  self.setUpCallbacksForBooleanOption(a1, "#" & a1, "#" & a1 & "_enabled",
    proc (): bool {.closure, raises: [].} =
      if self.model.getOptions().getPrimaryUserStatus(): option.canModify() else: false,
    proc (): bool {.closure, raises: [].} = option.getBool(),
    proc (value: bool) {.closure, raises: [].} = BoolOption(option).set(value))

proc setUpCallbacksForBooleanOption(self: SettingsScreenControllerBase, a0: string, a1: string, a2: string, a3: proc (): bool {.closure, raises: [].}, a4: proc (): bool {.closure, raises: [].}, a5: proc (a0: bool) {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setUpCallbacksForBooleanOptionV2".} =
  self.bindBool(initStringHash(a1), proc (): bool {.closure, raises: [].} = a4(), always)
  if a2.len != 0 and a3 != nil:
    self.bindBool(initStringHash(a2), proc (): bool {.closure, raises: [].} = a3(), always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(a0)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    if a3 != nil and not a3():
      return UiViewRequest(1)
    a5(data.state)
    UiViewRequest(1))

proc setUpCallbacksForBooleanOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: string, a3: string) {.impl: "settingsscreencontrollerbase_setUpCallbacksForBooleanOptionV3".} =
  discard self.model.getOptions()
  let option = Options.mOptions[a0]
  self.setUpCallbacksForBooleanOption(a1, a2, a3,
    proc (): bool {.closure, raises: [].} = option.canModify(),
    proc (): bool {.closure, raises: [].} = option.getBool(),
    proc (value: bool) {.closure, raises: [].} =
      if option.getBool() != value:
        option.toggle())

proc setUpCallbacksForChoiceOption(self: SettingsScreenControllerBase, a0: OptionID, a1: HashMap[string, int32], a2: string) {.impl: "settingsscreencontrollerbase_setUpCallbacksForChoiceOption".} =
  discard self.model.getOptions()
  let option = Options.mOptions[a0]
  self.setUpCallbacksForChoiceOption(a1, a2,
    proc (): bool {.closure, raises: [].} = option.canModify(),
    proc (): int32 {.closure, raises: [].} = option.getInt(),
    proc (value: int32) {.closure, raises: [].} = option.set(value))

proc registerChoice(self: SettingsScreenControllerBase, name: string, value: int32, enabled: proc (): bool {.closure, raises: [].}, getter: proc (): int32 {.closure, raises: [].}, setter: proc (a0: int32) {.closure, raises: [].}) {.raises: [].} =
  self.bindBool(initStringHash(name), proc (): bool {.closure, raises: [].} = getter() == value, always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    if not data.state:
      return UiViewRequest(0)
    if enabled != nil and not enabled():
      return UiViewRequest(0)
    setter(value)
    UiViewRequest(1))

proc setUpCallbacksForChoiceOption(self: SettingsScreenControllerBase, a0: HashMap[string, int32], a1: string, a2: proc (): bool {.closure, raises: [].}, a3: proc (): int32 {.closure, raises: [].}, a4: proc (a0: int32) {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setUpCallbacksForChoiceOptionV2".} =
  if a1.len != 0 and a2 != nil:
    self.bindBool(initStringHash(a1), proc (): bool {.closure, raises: [].} = a2(), always)
  for name, value in a0.pairs:
    self.registerChoice(name, value, a2, a3, a4)

proc setUpCallbacksForDropdownOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: HashMap[string, int32], a3: HashMap[int32, string]) {.impl: "settingsscreencontrollerbase_setUpCallbacksForDropdownOption".} =
  self.setUpCallbacksForDropdownOption(a0, a1, "#" & a1 & "_toggle_label", a2, a3, "#" & a1 & "_enabled")

proc setUpCallbacksForDropdownOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: string, a3: HashMap[string, int32], a4: HashMap[int32, string], a5: string) {.impl: "settingsscreencontrollerbase_setUpCallbacksForDropdownOptionV2".} =
  discard self.model.getOptions()
  let option = Options.mOptions[a0]
  self.setUpCallbacksForDropdownOption(a1, a2, a3, a4, a5,
    proc (): bool {.closure, raises: [].} = option.canModify(),
    proc (): int32 {.closure, raises: [].} = option.getInt(),
    proc (value: int32) {.closure, raises: [].} = option.set(value))

proc registerDropdownEntry(self: SettingsScreenControllerBase, dropdown: string, name: string, value: int32, enabled: proc (): bool {.closure, raises: [].}, getter: proc (): int32 {.closure, raises: [].}, setter: proc (a0: int32) {.closure, raises: [].}) {.raises: [].} =
  let self {.cursor.} = self
  self.bindBool(initStringHash(name), proc (): bool {.closure, raises: [].} = getter() == value, always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    if enabled == nil or enabled():
      setter(value)
    if data.state:
      self.dropdownStates[dropdown] = false
    UiViewRequest(1))

proc setUpCallbacksForDropdownOption(self: SettingsScreenControllerBase, a0: string, a1: string, a2: HashMap[string, int32], a3: HashMap[int32, string], a4: string, a5: proc (): bool {.closure, raises: [].}, a6: proc (): int32 {.closure, raises: [].}, a7: proc (a0: int32) {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setUpCallbacksForDropdownOptionV3".} =
  let self {.cursor.} = self
  if a4.len != 0 and a5 != nil:
    self.bindBool(initStringHash(a4), proc (): bool {.closure, raises: [].} = a5(), always)
  if not self.dropdownStates.contains(a0):
    self.dropdownStates.emplace(a0, false)
  self.registerButtonClickHandler(int16(self.getNameId("button.dropdown_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.dropdownStates[a0] = false
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId(a0)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    if a5 != nil and not a5():
      return UiViewRequest(0)
    self.dropdownStates[a0] = data.state
    UiViewRequest(1))
  self.bindBool(initStringHash("#" & a0), proc (): bool {.closure, raises: [].} =
    self.dropdownStates.mgetOrPut(a0, false), always)
  let labels = a3
  self.bindString(initStringHash(a1), proc (): string {.closure, raises: [].} =
    var label = ""
    for value, text in labels.pairs:
      if a6() == value:
        label = text
    I18n.get(label), always)
  for name, value in a2.pairs:
    self.registerDropdownEntry(a0, name, value, a5, a6, a7)

proc setUpCallbacksForDropdownOption(self: SettingsScreenControllerBase, a0: string, a1: string, a2: HashMap[string, int32], a3: HashMap[int32, string], a4: proc (): int32 {.closure, raises: [].}, a5: proc (a0: int32) {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setUpCallbacksForDropdownOptionV4".} =
  self.setUpCallbacksForDropdownOption(a0, a1, a2, a3, "", nil, a4, a5)

proc setUpCallbacksForFloatOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: string, a3: proc (a0: string, a1: float32, a2: bool): string {.closure, raises: [].}, a4: bool) {.impl: "settingsscreencontrollerbase_setUpCallbacksForFloatOption".} =
  let self {.cursor.} = self
  if not a4:
    self.setUpCallbacksForFloatOption(a0, a1, "#" & a1, "#" & a1 & "_enabled", "#" & a1 & "_slider_label", a2, a3)
    return
  discard self.model.getPrimaryUserOptions()
  let option = Options.mOptions[a0]
  self.setUpCallbacksForFloatOption(a1, "#" & a1, "#" & a1 & "_enabled", "#" & a1 & "_slider_label", option.getCaptionId(),
    proc (): bool {.closure, raises: [].} =
      if self.model.getOptions().getPrimaryUserStatus(): option.canModify() else: false,
    proc (): float32 {.closure, raises: [].} = option.getFloat(),
    proc (value: float32) {.closure, raises: [].} = FloatOption(option).set(value),
    proc (): float32 {.closure, raises: [].} = option.getFloatMin(),
    proc (): float32 {.closure, raises: [].} = option.getFloatMax(),
    a2, a3)

proc setUpCallbacksForFloatOption(self: SettingsScreenControllerBase, a0: string, a1: string, a2: string, a3: string, a4: string, a5: proc (): bool {.closure, raises: [].}, a6: proc (): float32 {.closure, raises: [].}, a7: proc (a0: float32) {.closure, raises: [].}, a8: proc (): float32 {.closure, raises: [].}, a9: proc (): float32 {.closure, raises: [].}, a10: string, a11: proc (a0: string, a1: float32, a2: bool): string {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setUpCallbacksForFloatOptionV2".} =
  let self {.cursor.} = self
  let maxValue = a9()
  let minValue = a8()
  let current = a6()
  self.sliderProgressValues[a1] = (current - minValue) / (maxValue - minValue)
  if a2.len != 0 and a5 != nil:
    self.bindBool(initStringHash(a2), proc (): bool {.closure, raises: [].} = a5(), always)
  self.bindFloat(initStringHash(a1), proc (): float32 {.closure, raises: [].} = self.getSliderProgressValue(a1), always)
  self.registerSliderFinishedEventHandler(int16(self.getNameId(a0)), proc (id: int32, sliderValue: float32): UiViewRequest {.closure, raises: [].} =
    if a5 != nil and not a5():
      return UiViewRequest(0)
    let lo = a8()
    let hi = a9()
    let value = a6()
    var percent = 50'i32
    if not ucomEq(hi, lo):
      let rounded = ftoi(round((value - lo) * 100'f32 / (hi - lo)))
      percent = if rounded <= 100: (if rounded >= 0: rounded else: 0) else: 100
    if ucomEq(float32(percent), sliderValue):
      return UiViewRequest(0)
    let lo2 = a8()
    let hi2 = a9()
    var newValue = lo2
    if not ucomEq(lo2, hi2):
      let v = float32(ftoi(sliderValue * 100'f32)) * 0.01'f32 * (hi2 - lo2) + lo2
      let clampedLow = if lo2 > v: lo2 else: v
      newValue = if hi2 < v: hi2 else: clampedLow
    a7(newValue)
    UiViewRequest(1))
  self.registerSliderChangedEventHandler(int16(self.getNameId(a0)), proc (id: int32, sliderValue: float32): UiViewRequest {.closure, raises: [].} =
    if a5 != nil and not a5():
      return UiViewRequest(0)
    self.sliderProgressValues[a1] = sliderValue
    UiViewRequest(1))
  self.bindString(initStringHash(a3), proc (): string {.closure, raises: [].} =
    let progress = self.getSliderProgressValue(a1)
    var value: float32
    var percent: bool
    if ucomEq(0'f32, minValue) and ucomEq(maxValue, 1'f32):
      value = progress * 100'f32
      percent = true
    else:
      value = (maxValue - minValue) * progress + minValue
      percent = false
    let text = a11(a10, value, percent)
    let label = I18n.get(a4)
    I18n.get("options.sliderLabelFormat", @[label, text]), always)

proc setUpCallbacksForFloatOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: string, a3: string, a4: string, a5: string, a6: proc (a0: string, a1: float32, a2: bool): string {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setUpCallbacksForFloatOptionV3".} =
  discard self.model.getOptions()
  let option = Options.mOptions[a0]
  self.setUpCallbacksForFloatOption(a1, a2, a3, a4, option.getCaptionId(),
    proc (): bool {.closure, raises: [].} = option.canModify(),
    proc (): float32 {.closure, raises: [].} = option.getFloat(),
    proc (value: float32) {.closure, raises: [].} = FloatOption(option).set(value),
    proc (): float32 {.closure, raises: [].} = option.getFloatMin(),
    proc (): float32 {.closure, raises: [].} = option.getFloatMax(),
    a5, a6)

proc setUpCallbacksForFloatOption(self: SettingsScreenControllerBase, a0: string, a1: string, a2: string, a3: string, a4: proc (): string {.closure, raises: [].}, a5: proc (): bool {.closure, raises: [].}, a6: proc (): float32 {.closure, raises: [].}, a7: proc (a0: float32) {.closure, raises: [].}, a8: proc (): float32 {.closure, raises: [].}, a9: proc (): float32 {.closure, raises: [].}, a10: string, a11: proc (a0: string, a1: float32, a2: bool): string {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_setUpCallbacksForFloatOptionV4".} =
  let label = a4()
  self.setUpCallbacksForFloatOption(a0, a1, a2, a3, label, a5, a6, a7, a8, a9, a10, a11)

proc getStepSliderValue(self: SettingsScreenControllerBase, a0: proc (): int32 {.closure, raises: [].}, a1: string, a2: bool): int32 {.impl: "settingsscreencontrollerbase_getStepSliderValue".} =
  if not a2:
    if self.stepSliderValues.contains(a1):
      return self.stepSliderValues.getOrDefault(a1)
  a0()

proc getSliderProgressValue(self: SettingsScreenControllerBase, name: string): float32 {.impl: "settingsscreencontrollerbase_getSliderProgressValue".} =
  if self.sliderProgressValues.contains(name):
    return self.sliderProgressValues.getOrDefault(name)
  0'f32

proc setUpCallbacksForStepOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: proc (a0: int32): string {.closure, raises: [].}, a3: bool, a4: bool) {.impl: "settingsscreencontrollerbase_setUpCallbacksForStepOption".} =
  let self {.cursor.} = self
  if not a4:
    self.setUpCallbacksForStepOption(a0, a1, "#" & a1, "#" & a1 & "_enabled", "#" & a1 & "_steps", "#" & a1 & "_slider_label", a2, a3)
    return
  discard self.model.getPrimaryUserOptions()
  let option = Options.mOptions[a0]
  self.setUpCallbacksForStepOption(a1, "#" & a1, "#" & a1 & "_enabled", "#" & a1 & "_steps", "#" & a1 & "_slider_label", option.getCaptionId(),
    proc (): bool {.closure, raises: [].} =
      if self.model.getOptions().getPrimaryUserStatus(): option.canModify() else: false,
    proc (): seq[int32] {.closure, raises: [].} = option.getValues(),
    proc (): int32 {.closure, raises: [].} = option.getInt(),
    proc (value: int32) {.closure, raises: [].} = option.set(value),
    a2, a3)

proc setUpCallbacksForStepOption(self: SettingsScreenControllerBase, a0: string, a1: string, a2: string, a3: string, a4: string, a5: string, a6: proc (): bool {.closure, raises: [].}, a7: proc (): seq[int32] {.closure, raises: [].}, a8: proc (): int32 {.closure, raises: [].}, a9: proc (a0: int32) {.closure, raises: [].}, a10: proc (a0: int32): string {.closure, raises: [].}, a11: bool) {.impl: "settingsscreencontrollerbase_setUpCallbacksForStepOptionV2".} =
  let self {.cursor.} = self
  if a6 != nil and a2.len != 0:
    self.bindBool(initStringHash(a2), proc (): bool {.closure, raises: [].} = a6(), always)
  self.bindInt(initStringHash(a1), proc (): int32 {.closure, raises: [].} =
    let current = self.getStepSliderValue(a8, a1, a11)
    let values = a7()
    var index = -1'i32
    for i in 0 ..< values.len:
      if values[i] == current:
        index = int32(i)
        break
    if index >= 0: index else: 0, always)
  self.bindInt(initStringHash(a3), proc (): int32 {.closure, raises: [].} =
    let count = int32(a7().len)
    if count != 0: count else: 1, always)
  self.bindString(initStringHash(a4), proc (): string {.closure, raises: [].} =
    let current = self.getStepSliderValue(a8, a1, a11)
    let text = a10(current)
    I18n.get("options.sliderLabelFormat", @[I18n.get(a5), text]), always)
  let sliderId = int16(self.getNameId(a0))
  if not a11:
    self.registerSliderChangedEventHandler(sliderId, proc (id: int32, sliderValue: float32): UiViewRequest {.closure, raises: [].} =
      if a6 != nil and not a6():
        return UiViewRequest(0)
      let values = a7()
      let current = self.getStepSliderValue(a8, a1, false)
      let index = ftoi(sliderValue)
      let currentIndex = stepIndexOf(values, current)
      if int32(values.len) > index and currentIndex != index:
        self.stepSliderValues[a1] = values[index]
        return UiViewRequest(1)
      UiViewRequest(0))
    self.registerSliderFinishedEventHandler(int16(self.getNameId(a0)), proc (id: int32, sliderValue: float32): UiViewRequest {.closure, raises: [].} =
      if a6 != nil and not a6():
        return UiViewRequest(0)
      let values = a7()
      a9(values[ftoi(sliderValue)])
      if self.stepSliderValues.contains(a1):
        self.stepSliderValues.del(a1)
      UiViewRequest(0))
  else:
    self.registerSliderChangedEventHandler(sliderId, proc (id: int32, sliderValue: float32): UiViewRequest {.closure, raises: [].} =
      if a6 != nil and not a6():
        return UiViewRequest(0)
      let values = a7()
      let current = a8()
      let index = ftoi(sliderValue)
      let currentIndex = stepIndexOf(values, current)
      if int32(values.len) > index and currentIndex != index:
        a9(values[index])
        return UiViewRequest(1)
      UiViewRequest(0))

proc setUpCallbacksForStepOption(self: SettingsScreenControllerBase, a0: OptionID, a1: string, a2: string, a3: string, a4: string, a5: string, a6: proc (a0: int32): string {.closure, raises: [].}, a7: bool) {.impl: "settingsscreencontrollerbase_setUpCallbacksForStepOptionV3".} =
  discard self.model.getOptions()
  let option = Options.mOptions[a0]
  self.setUpCallbacksForStepOption(a1, a2, a3, a4, a5, option.getCaptionId(),
    proc (): bool {.closure, raises: [].} = option.canModify(),
    proc (): seq[int32] {.closure, raises: [].} = option.getValues(),
    proc (): int32 {.closure, raises: [].} = option.getInt(),
    proc (value: int32) {.closure, raises: [].} = option.set(value),
    a6, a7)

proc setUpCallbacksForStepOption(self: SettingsScreenControllerBase, a0: string, a1: string, a2: string, a3: string, a4: string, a5: proc (): string {.closure, raises: [].}, a6: proc (): bool {.closure, raises: [].}, a7: proc (): seq[int32] {.closure, raises: [].}, a8: proc (): int32 {.closure, raises: [].}, a9: proc (a0: int32) {.closure, raises: [].}, a10: proc (a0: int32): string {.closure, raises: [].}, a11: bool) {.impl: "settingsscreencontrollerbase_setUpCallbacksForStepOptionV4".} =
  let label = a5()
  self.setUpCallbacksForStepOption(a0, a1, a2, a3, a4, label, a6, a7, a8, a9, a10, a11)

proc confirmationNoAchievementsDialog(self: SettingsScreenControllerBase, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "settingsscreencontrollerbase_confirmationNoAchievementsDialog".} =
  var data = ModalScreenData()
  data.message = "options.turnOffAchievements.message"
  data.title = "options.turnOffAchievements"
  data.firstButton = "options.continue"
  data.secondButton = "options.goBack"
  self.displayCustomModalPopup(data, callback)
