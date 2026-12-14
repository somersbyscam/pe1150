import api

proc construct(self: InBedScreenController, model: MinecraftScreenModel, player: Player) {.impl: "inbedscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.player = player
  self.registerEventHandlers()

proc registerEventHandlers(self: InBedScreenController) {.impl: "inbedscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.wake_up_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.player.stopSleepInBed(true, true)
    self.model.leaveScreen()
    UiViewRequest(8))

proc isStillValid(self: InBedScreenController): bool {.impl: "inbedscreencontroller_isStillValid".} =
  self.player.isSleeping()

proc destruct(self: InBedScreenController) {.impl: "inbedscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)
