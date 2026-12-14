import api

proc construct(self: EncryptionWarningScreenController, model: MinecraftScreenModel, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "encryptionwarningscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.callback = callback

proc destruct(self: EncryptionWarningScreenController) {.impl: "encryptionwarningscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc onOpen(self: EncryptionWarningScreenController) {.impl: "encryptionwarningscreencontroller_onOpen".} =
  let w = weak(self)
  self.displayStandardModalPopup("options.websocketEncryption", "options.websocketEncryptionWarningLabel", ModalScreenButtonMode(0), proc (accepted: bool) {.closure, raises: [].} =
    let controller = w.lock()
    if controller != nil:
      controller.callback(accepted)
      controller.model.leaveScreen())
  ScreenController_onOpen(self)
