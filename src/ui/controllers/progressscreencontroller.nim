import api
import game/components/componentstypes
import ui/controllers/screenproperties
import ui/controllers/controlbindings

proc construct(self: ProgressScreenController, model: MinecraftScreenModel, title: string, handler: ProgressHandler, a3: bool, a4: bool) {.impl: "progressscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a7 = a4
  self.title = title
  self.progressHandler = handler
  self.setupProgressScreen(false)

proc setupProgressScreen(self: ProgressScreenController, a0: bool) {.impl: "progressscreencontroller_setupProgressScreen".} =
  self.setExitBehavior(ScreenExitBehavior(3))
  let vr = self.model.getHoloInput().isVRMode()
  var fps = 5'u32
  if vr:
    fps = cast[uint32](self.model.getHoloInput().getWorkerFramerate())
  Scheduler.singleton()[].setTargetFPS(fps)
  self.registerEventHandlers()
  self.registerProgressBindings()
  self.model.waitingResourcePackConfimation()

proc construct(self: ProgressScreenController, model: MinecraftScreenModel, title: string, handlers: seq[ProgressHandler], a3: bool) {.impl: "progressscreencontroller_constructV2".} =
  construct(MinecraftScreenController(self), model)
  self.title = title
  self.progressHandlers = handlers
  self.progressHandler = self.progressHandlers[0]
  self.progressHandlers.delete(0)
  self.setupProgressScreen(false)

proc destruct(self: ProgressScreenController) {.impl: "progressscreencontroller_destruct".} =
  let scheduler = Scheduler.singleton()
  scheduler[].setTargetFPS(cast[uint32](self.model.getHoloInput().getWorkerFramerate()))
  MinecraftScreenController_destruct(self)

proc handleGameEventNotification(self: ProgressScreenController, notification: UiGameEventNotification) {.impl: "progressscreencontroller_handleGameEventNotification".} =
  if int32(notification) == 7:
    self.model.confirmResourcePackDownload(ResourcePackResponse(3), false)
  elif int32(notification) == 6:
    self.unk1e4 = true
  ScreenController_handleGameEventNotification(self, notification)

proc texturePacksRequired(info: ResourcePacksInfoData): bool {.raises: [].} =
  info.mustAccept

proc tick(self: ProgressScreenController): uint32 {.impl: "progressscreencontroller_tick".} =
  if not self.started:
    self.started = true
    self.startTime = systemClockNowNs()
    return 0
  if not self.unk1a5:
    if not self.model.signinInProgress():
      self.progressHandler.onStart(self.model)
      self.unk1a5 = true
      self.startTime = systemClockNowNs()
  let state = int32(self.progressHandler.getLoadingState(self.model))
  if state == 0x10:
    if self.progressHandlers.len == 0:
      if not self.unk1b0:
        self.unk1b0 = true
      self.model.setScreenFadeAlpha(1.0'f32, 0.0'f32)
      self.model.navigateToGamePlayScreen()
      if not self.model.getVRShowComfortSelectScreen():
        ProgressScreenController.mHasShownVRControlScreen = true
      if self.model.shouldPushVRControlScreen() and not ProgressScreenController.mHasShownVRControlScreen:
        self.model.pushVRSchemeScreen(true)
        ProgressScreenController.mHasShownVRControlScreen = true
    else:
      self.unk1a6 = true
  elif state == 0x20:
    self.model.navigateToDisconnectScreen("", "progressScreen.cantConnect")
  result = MinecraftScreenController_tick(self)
  self.progressHandler.tick(self.model)
  if self.unk1a6:
    self.unk1a5 = false
    self.unk1a6 = false
    self.progressHandler = self.progressHandlers[0]
    self.progressHandlers.delete(0)
  result = result or 1
  if self.unk1e4 and self.progressHandler.kind == 2:
    let info = addr self.model.getResourcePacksInfoData()
    if info[].unk4.len == 0 and info[].unk10.len == 0:
      self.model.confirmResourcePackDownload(ResourcePackResponse(3), false)
    else:
      self.openConfimationdDialog()
    self.unk1e4 = false

proc getLoadingState(self: ProgressScreenController): int32 {.impl: "progressscreencontroller_getLoadingState".} =
  int32(self.progressHandler.getLoadingState(self.model))

proc joinAndDownloadText(key: string, size: uint64): string {.raises: [].} =
  I18n.get(key, @[Util.getFilesizeString(size)])

proc openConfimationdDialog(self: ProgressScreenController) {.impl: "progressscreencontroller_openConfimationdDialog".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.join_and_download_all")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.closeModalDialog()
    self.model.confirmResourcePackDownload(ResourcePackResponse(2), true)
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.leave")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.closeModalDialog()
    self.model.leaveGame(false)
    Scheduler.singleton()[].setTargetFPS(cast[uint32](self.model.getHoloInput().getWorkerFramerate()))
    self.model.confirmResourcePackDownload(ResourcePackResponse(1), false)
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.join")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.closeModalDialog()
    self.model.confirmResourcePackDownload(ResourcePackResponse(3), false)
    UiViewRequest(0))
  self.bindString(bindingHash("#empty_binding"), proc (): string {.closure, raises: [].} =
    "", bindAlways)
  let info = addr self.model.getResourcePacksInfoData()
  var addOnSize = 0'u64
  for pack in info[].unk4:
    addOnSize = addOnSize + pack.size
  var textureSize = 0'u64
  for pack in info[].unk10:
    textureSize = textureSize + pack.size
  if info[].unk4.len == 0:
    self.bindString(bindingHash("#join_and_download"), proc (): string {.closure, raises: [].} =
      joinAndDownloadText("progressScreen.dialog.button.joinAndDownload", textureSize), bindAlways)
    if not texturePacksRequired(info[]):
      self.openModalDialog("texture_pack_optional")
    else:
      self.openModalDialog("texture_pack_required")
  elif info[].unk10.len == 0 or not texturePacksRequired(info[]):
    self.bindString(bindingHash("#join_and_download"), proc (): string {.closure, raises: [].} =
      joinAndDownloadText("progressScreen.dialog.button.joinAndDownload", addOnSize + textureSize), bindAlways)
    if info[].unk10.len == 0:
      self.openModalDialog("add_on_only")
    else:
      self.openModalDialog("add_on_with_texture_pack")
  else:
    self.registerButtonClickHandler(int16(self.getNameId("button.join_and_download_needed")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
      self.closeModalDialog()
      self.model.confirmResourcePackDownload(ResourcePackResponse(2), false)
      UiViewRequest(0))
    self.bindString(bindingHash("#join_and_download_everything"), proc (): string {.closure, raises: [].} =
      joinAndDownloadText("progressScreen.dialog.button.joinAndDownload.everything", addOnSize + textureSize), bindAlways)
    self.bindString(bindingHash("#join_and_download_only_add_on"), proc (): string {.closure, raises: [].} =
      joinAndDownloadText("progressScreen.dialog.button.joinAndDownload.onlyBehaviorPacks", addOnSize), bindAlways)
    self.openModalDialog("add_on_with_optional_texture_pack")

proc getAdditionalScreenInfo(self: ProgressScreenController): string {.impl: "progressscreencontroller_getAdditionalScreenInfo".} =
  " - " & self.title

proc addStaticScreenVars(self: ProgressScreenController, vars: var JsonValue) {.impl: "progressscreencontroller_addStaticScreenVars".} =
  let slot = addr vars.mget("$force_render_below")
  assign(slot[], toJson(self.unk1a7))
  ScreenController_addStaticScreenVars(self, vars)

proc getGamepadHelperVisible(self: ProgressScreenController): bool {.impl: "progressscreencontroller_getGamepadHelperVisible".} =
  if not MinecraftScreenController_getGamepadHelperVisible(self):
    return false
  self.isInCancellableState()

proc isInCancellableState(self: ProgressScreenController): bool {.impl: "progressscreencontroller_isInCancellableState".} =
  let state = cast[uint32](int32(self.progressHandler.getLoadingState(self.model)))
  let now = systemClockNowNs()
  if (state and 0x40000000'u32) != 0:
    return true
  (state and 0x80000000'u32) != 0 and now - self.startTime >= 5_000_000_000'i64

proc getButtonADescription(self: ProgressScreenController): string {.impl: "progressscreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"

proc registerEventHandlers(self: ProgressScreenController) {.impl: "progressscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if not self.isInCancellableState():
      return UiViewRequest(0)
    self.progressHandler.onExit(self.model)
    Scheduler.singleton()[].setTargetFPS(cast[uint32](self.model.getHoloInput().getWorkerFramerate()))
    self.progressHandler.onCancel(self.model)
    UiViewRequest(8))

proc registerProgressBindings(self: ProgressScreenController) {.impl: "progressscreencontroller_registerProgressBindings".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.close_dialog")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.closeModalDialog()
    UiViewRequest(0))
  self.bindString(bindingHash("#title_text"), proc (): string {.closure, raises: [].} =
    self.progressHandler.getTitleText(), bindAlways)
  self.bindString(bindingHash("#progress_text"), proc (): string {.closure, raises: [].} =
    self.progressHandler.getProgressMessage(self.model), bindAlways)
  self.bindString(bindingHash("#button_a_description"), proc (): string {.closure, raises: [].} =
    "controller.buttonTip.select", bindAlways)
  self.bindBool(bindingHash("#cancel_visible"), proc (): bool {.closure, raises: [].} =
    self.isInCancellableState(), bindAlways)
  self.bindBool(bindingHash("#cancel_not_visible"), proc (): bool {.closure, raises: [].} =
    not self.isInCancellableState(), bindAlways)
  self.bindBool(bindingHash("#bar_animation_visible"), proc (): bool {.closure, raises: [].} =
    if not self.progressHandler.showLoadingBar():
      return true
    self.isInCancellableState(), bindAlways)
  self.bindBool(bindingHash("#loading_bar_visible"), proc (): bool {.closure, raises: [].} =
    self.progressHandler.showLoadingBar(), bindAlways)
  self.bindFloat(bindingHash("#loading_bar_total_amount"), proc (): float32 {.closure, raises: [].} =
    100.0'f32, bindAlways)
  self.bindFloat(bindingHash("#loading_bar_current_amount"), proc (): float32 {.closure, raises: [].} =
    if int32(self.progressHandler.getLoadingState(self.model)) == 0x10:
      return 100.0'f32
    self.progressHandler.getLoadingProgress(self.model), bindAlways)

proc getProgressMessage(self: ProgressScreenController): string {.impl: "progressscreencontroller_getProgressMessage".} =
  self.progressHandler.getProgressMessage(self.model)

proc openModalDialog(self: ProgressScreenController, message: string) {.impl: "progressscreencontroller_openModalDialog".} =
  let bag = newUIPropertyBag()
  bag.setProp("name", "popup_dialog")
  bag.setProp("exclusive", true)
  bag.setProp("control_id", message)
  self.controlFactoryCreateCallback("popup_dialog_factory", bag)
