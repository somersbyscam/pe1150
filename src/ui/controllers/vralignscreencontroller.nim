import api
import ui/controllers/screenproperties

proc construct(self: VRAlignScreenController, model: MinecraftScreenModel) {.impl: "vralignscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a5 = true
  self.registerEventHandlers()
  self.registerBindings()
  self.setExitBehavior(ScreenExitBehavior(1))

proc registerEventHandlers(self: VRAlignScreenController) {.impl: "vralignscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.onButtonClick("button.mouse_clicked_vralign"):
    if not self.model.getHoloInput().isFeatureEnabled(0x100):
      return UiViewRequest(1)
    self.model.leaveScreen()
    UiViewRequest(8)
  self.onButtonClick("button.controller_select"):
    let required = self.model.getHoloInput().numRequiredControllers()
    if required > self.getNumControllers():
      return UiViewRequest(1)
    self.model.leaveScreen()
    UiViewRequest(8)

proc registerBindings(self: VRAlignScreenController) {.impl: "vralignscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  if self.model.getHoloInput().numRequiredControllers() >= 1:
    self.bindStringTo("#warning"): I18n.get("vr.warning.controllerRequired")
    self.bindStringTo("#message"): I18n.get("vr.alignscreen.pressButtonX")
    self.bindBoolTo("#showwarning"): self.getNumControllers() < self.model.getHoloInput().numRequiredControllers()
  elif not self.model.getHoloInput().isFeatureEnabled(0x100):
    self.bindStringTo("#warning"): I18n.get("vr.warning.controllerRecommended")
    self.bindStringTo("#message"): I18n.get("vr.alignscreen.pressAnyButton")
    self.bindBoolTo("#showwarning"): self.getNumControllers() == 0
  else:
    self.bindStringTo("#warning"): I18n.get("vr.warning.controllerOrMouseRecommended")
    self.bindStringTo("#message"): I18n.get("vr.alignscreen.pressButtonXOrMouse")
    self.bindBoolTo("#showwarning"): false
  let edition = AppPlatform.singleton().getEdition()
  let holographic = self.model.getHoloInput().holographicMode()
  if (holographic and 1) != 0 and edition == "pocket":
    self.bindStringTo("#vr_alignscreen_text"): "vr.alignscreen.info"
  else:
    self.bindStringTo("#vr_alignscreen_text"): "vr.alignscreen.info_viewbutton"

proc destruct(self: VRAlignScreenController) {.impl: "vralignscreencontroller_destruct".} =
  discard

proc tick(self: VRAlignScreenController): uint32 {.impl: "vralignscreencontroller_tick".} =
  let base = MinecraftScreenController_tick(self)
  if self.unk1a5:
    self.unk1a5 = false
    self.model.getHoloInput().resetBaseFrameOfReference(1.0'f32, false)
  base or 1'u32

proc getNumControllers(self: VRAlignScreenController): int32 {.impl: "vralignscreencontroller_getNumControllers".} =
  let pads = GameControllerManager.sGamePadManager.getConnectedGameControllers()
  let motion = GameControllerManager.sMotionControllerManager.getConnectedGameControllers()
  int32(motion.len) + int32(pads.len)
