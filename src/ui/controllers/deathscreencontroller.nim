import api

proc construct(self: DeathScreenController, model: MinecraftScreenModel) {.impl: "deathscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.registerEventHandlers()

proc registerEventHandlers(self: DeathScreenController) {.impl: "deathscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.respawn_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.respawnPlayer()
    self.model.leaveScreen()
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.main_menu_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.leaveGame(true)
    UiViewRequest(8))

proc destruct(self: DeathScreenController) {.impl: "deathscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)
