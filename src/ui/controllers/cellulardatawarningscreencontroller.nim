import api

proc construct(self: CellularDataWarningScreenController, model: MinecraftScreenModel, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "cellulardatawarningscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.callback = callback

proc destruct(self: CellularDataWarningScreenController) {.impl: "cellulardatawarningscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc onOpen(self: CellularDataWarningScreenController) {.impl: "cellulardatawarningscreencontroller_onOpen".} =
  let w = weak(self)
  self.displayStandardModalPopup("options.allowCellularData", "options.cellularDataWarningLabel", ModalScreenButtonMode(0), proc (accepted: bool) {.closure, raises: [].} =
    let controller = w.lock()
    if controller != nil:
      controller.callback(accepted)
      controller.model.leaveScreen())
  ScreenController_onOpen(self)
