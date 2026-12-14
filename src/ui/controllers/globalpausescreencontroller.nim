import api

proc construct(self: GlobalPauseScreenController, model: MinecraftScreenModel) {.impl: "globalpausescreencontroller_construct".} =
  let self {.cursor.} = self
  let model {.cursor.} = model
  construct(MinecraftScreenController(self), model)
  self.model.setSimPaused(true)
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_quit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToLeaveLevelScreen()
    UiViewRequest(0))

proc destruct(self: GlobalPauseScreenController) {.impl: "globalpausescreencontroller_destruct".} =
  self.model.setSimPaused(false)
  MinecraftScreenController_destruct(self)

proc tick(self: GlobalPauseScreenController): uint32 {.impl: "globalpausescreencontroller_tick".} =
  result = MinecraftScreenController_tick(self)
  if not self.model.getSimPaused():
    discard self.tryExit()
