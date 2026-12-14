import api

proc initFromOption(self: SafeZoneScreenController, option: Option) =
  let low = option.getFloatMin()
  let high = option.getFloatMax()
  let current = option.getFloat()
  self.unk1ac = current
  if zfEq(high, low):
    self.unk1a8 = 0.5'f32
  else:
    self.unk1a8 = (current - low) / (high - low)

proc construct(self: SafeZoneScreenController, model: MinecraftScreenModel) {.impl: "safezonescreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a8 = 0.0'f32
  self.unk1ac = 0.0'f32
  discard self.model.getOptions()
  self.initFromOption(Options.mOptions[OptionID.safeZone])
  self.registerEventHandlers()
  self.registerBindings()

proc initFromCurrentSafeZoneValue(self: SafeZoneScreenController) {.impl: "safezonescreencontroller_initFromCurrentSafeZoneValue".} =
  discard self.model.getOptions()
  self.initFromOption(Options.mOptions[OptionID.safeZone])

proc registerEventHandlers(self: SafeZoneScreenController) {.impl: "safezonescreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.confirm_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.tryExit()))
  self.registerSliderChangedEventHandler(int16(self.getNameId("safe_zone")), proc (id: int32, value: float32): UiViewRequest {.closure, raises: [].} =
    self.unk1a8 = value
    discard self.model.getOptions()
    let option = Options.mOptions[OptionID.safeZone]
    let low = option.getFloatMin()
    let high = option.getFloatMax()
    if not (value >= 0.0'f32):
      self.unk1ac = low
    elif value > 1.0'f32:
      self.unk1ac = high
    else:
      self.unk1ac = low + (high - low) * value
    UiViewRequest(1))

proc registerBindings(self: SafeZoneScreenController) {.impl: "safezonescreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindFloat(initStringHash("#local_safe_zone_offset"), proc (): float32 {.closure, raises: [].} =
    (1.0'f32 - self.unk1ac) * 0.5'f32, proc (): bool {.closure, raises: [].} = true)
  self.bindFloat(StringHash(hash: 0x1c390b96'u32), proc (): float32 {.closure, raises: [].} =
    self.unk1a8, proc (): bool {.closure, raises: [].} = true)
  self.bindString(initStringHash("#safe_zone_slider_label"), proc (): string {.closure, raises: [].} =
    let percent = Util.toString(self.unk1ac * 100.0'f32)
    discard self.model.getOptions()
    let caption = I18n.get(Options.mOptions[OptionID.safeZone].getCaptionId())
    I18n.get("options.sliderLabelFormat", @[caption, percent]), proc (): bool {.closure, raises: [].} = true)

proc tryExit(self: SafeZoneScreenController): uint32 {.impl: "safezonescreencontroller_tryExit".} =
  discard self.model.getOptions()
  if feq(Options.mOptions[OptionID.safeZone].getFloat(), self.unk1ac):
    self.setExitBehavior(ScreenExitBehavior(0))
  else:
    discard self.model.getOptions()
    FloatOption(Options.mOptions[OptionID.safeZone]).set(self.unk1ac)
    self.setExitBehavior(ScreenExitBehavior(2))
  MinecraftScreenController_tryExit(self)

proc destruct(self: SafeZoneScreenController) {.impl: "safezonescreencontroller_destruct".} =
  discard
