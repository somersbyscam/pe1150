import api

proc construct(self: VRInformationScreenController, model: MinecraftScreenModel) {.impl: "vrinformationscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.setExitBehavior(ScreenExitBehavior(0))
  self.registerEventHandlers()

proc registerEventHandlers(self: VRInformationScreenController) {.impl: "vrinformationscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_vr_more_options")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.leaveScreen()
    self.model.navigateToOptionsScreen(SettingsTabIndex(0x10), true)
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_vr_back")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.leaveScreen()
    self.model.pushVRSchemeScreen(self.model.isVRComfortControlMode())
    UiViewRequest(8))

proc registerBindings(self: VRInformationScreenController) {.impl: "vrinformationscreencontroller_registerBindings".} =
  discard

proc destruct(self: VRInformationScreenController) {.impl: "vrinformationscreencontroller_destruct".} =
  discard

proc getButtonADescription(self: VRInformationScreenController): string {.impl: "vrinformationscreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"
