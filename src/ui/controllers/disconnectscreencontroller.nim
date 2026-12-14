import api

proc construct(self: DisconnectScreenController, model: MinecraftScreenModel, title: string, message: string) {.impl: "disconnectscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.title = title
  self.message = message
  self.unk1b0 = false
  self.registerEventHandlers()
  self.registerBindings()
  self.model.setScreenFadeAlpha(1.0'f32, 1.0'f32)

proc registerEventHandlers(self: DisconnectScreenController) {.impl: "disconnectscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_check_store")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.launchStore()
    UiViewRequest(0))

proc registerBindings(self: DisconnectScreenController) {.impl: "disconnectscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  let always = proc (): bool {.closure, raises: [].} = true
  self.bindString(StringHash(hash: 0xca5206c2'u32), proc (): string {.closure, raises: [].} = self.title, always)
  self.bindString(StringHash(hash: 0x736e4642'u32), proc (): string {.closure, raises: [].} = self.message, always)
  self.bindString(StringHash(hash: 0xf5bf52f3'u32), proc (): string {.closure, raises: [].} = "controller.buttonTip.select", always)

proc destruct(self: DisconnectScreenController) {.impl: "disconnectscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc getButtonADescription(self: DisconnectScreenController): string {.impl: "disconnectscreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"

proc tick(self: DisconnectScreenController): uint32 {.impl: "disconnectscreencontroller_tick".} =
  if not self.unk1b0:
    self.model.leaveGame(false)
    self.unk1b0 = true
    self.model.setScreenFadeAlpha(1.0'f32, 0.0'f32)
  MinecraftScreenController_tick(self)

proc getAdditionalScreenInfo(self: DisconnectScreenController): string {.impl: "disconnectscreencontroller_getAdditionalScreenInfo".} =
  " - " & self.message
