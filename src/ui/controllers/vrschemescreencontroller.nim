import api
import game/components/componentstypes

proc applyRadioState(self: VRSchemeScreenController, bag: UIPropertyBag) =
  var state = self.unk1a5
  let json = bag.bag.json
  if not json.isNull() and json.isObject():
    let value = json["classic_radio_button_state"]
    if value.isBool():
      state = value.asBool(false)
  self.unk1a5 = not state
  self.model.setVRControlMode(self.unk1a5)

proc construct(self: VRSchemeScreenController, model: MinecraftScreenModel, a1: bool) {.impl: "vrschemescreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a5 = a1
  self.unk1a6 = true
  self.unk1a7 = true
  self.setExitBehavior(ScreenExitBehavior(0))
  self.registerEventHandlers()
  self.registerBindings()

proc registerEventHandlers(self: VRSchemeScreenController) {.impl: "vrschemescreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.applyRadioState(bag)
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_vr_more_information")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.applyRadioState(bag)
    self.model.leaveScreen()
    self.model.pushVRInformationScreen()
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_cancel")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.setVRControlMode(true)
    self.model.leaveScreen()
    UiViewRequest(8))

proc registerBindings(self: VRSchemeScreenController) {.impl: "vrschemescreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindBool(StringHash(hash: 0xa305b14a'u32), proc (): bool {.closure, raises: [].} =
    self.unk1a6 = false
    self.unk1a5, proc (): bool {.closure, raises: [].} = self.unk1a6)
  self.bindBool(StringHash(hash: 0x1ca8cd94'u32), proc (): bool {.closure, raises: [].} =
    self.unk1a7 = false
    not self.unk1a5, proc (): bool {.closure, raises: [].} = self.unk1a7)

proc destruct(self: VRSchemeScreenController) {.impl: "vrschemescreencontroller_destruct".} =
  discard

proc getButtonADescription(self: VRSchemeScreenController): string {.impl: "vrschemescreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"
