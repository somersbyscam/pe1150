import api

proc construct(self: NoWifiWarningScreenController, model: MinecraftScreenModel) {.impl: "nowifiwarningscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)

proc destruct(self: NoWifiWarningScreenController) {.impl: "nowifiwarningscreencontroller_destruct".} =
  discard

proc onOpen(self: NoWifiWarningScreenController) {.impl: "nowifiwarningscreencontroller_onOpen".} =
  let w = weak(self)
  self.displayStandardModalPopup("", "disconnectionScreen.nowifi", ModalScreenButtonMode(1), proc (ok: bool) {.closure, raises: [].} =
    let controller = w.lock()
    if controller != nil:
      controller.model.leaveScreen())
  ScreenController_onOpen(self)
