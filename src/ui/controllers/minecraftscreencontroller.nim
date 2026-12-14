import api
import game/components/componentstypes
import ui/controllers/screenproperties
import ui/controllers/controlbindings

proc onDictationEvent(self: MinecraftScreenController, text: string) {.impl: "minecraftscreencontroller_onDictationEvent".} =
  discard

proc getItemStackSizeAsString(T: typedesc[MinecraftScreenController], item: ItemInstance): string {.impl: "minecraftscreencontroller_getItemStackSizeAsString".} =
  result = ""
  if item.valid and item.item != nil and not item.isNull() and item.count > 1'u8:
    var buffer: array[4, char]
    discard GuiData.itemCountItoa(addr buffer[0], int32(item.count))
    result = $cast[cstring](addr buffer[0])

proc construct(self: MinecraftScreenController, model: MinecraftScreenModel) {.impl: "minecraftscreencontroller_construct".} =
  construct(ScreenController(self), model.getNameRegistry()[])
  self.unk174 = 0
  self.unk178 = 0
  self.model = model
  self.modalCallback = nil
  self.leaveScreenRequested = false
  self.exitBehavior = ScreenExitBehavior(0)
  self.inputMode = 0
  self.holoUIInputMode = 0
  self.unk190 = false
  self.registerEventHandlers()
  self.registerBindings()

proc registerEventHandlers(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.tryExit()))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_open_uri")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let link = bag.getString("#hyperlink", "")
    var approved = false
    for entry in MinecraftScreenController.getApprovedLinks()[]:
      if entry == link:
        approved = true
        break
    if approved:
      self.model.openUriLink(link)
    UiViewRequest(8))
  self.registerInputModechangedEventHandler(proc (data: var InputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].} =
    self.inputMode = data.mode
    UiViewRequest(1))
  self.registerHoloInputModeChangedEventHandler(proc (data: var HoloInputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].} =
    self.holoUIInputMode = data.mode
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("popup_dialog.first_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.onModalEventReceived(true): UiViewRequest(8) else: UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("popup_dialog.second_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.onModalEventReceived(false): UiViewRequest(8) else: UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("popup_dialog.escape")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.onModalEventReceived(false): UiViewRequest(8) else: UiViewRequest(1))

proc registerBindings(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(bindingHash("#button_a_description"), proc (): string {.closure, raises: [].} =
    self.getButtonADescription(), bindAlways)
  self.bindString(bindingHash("#button_b_description"), proc (): string {.closure, raises: [].} =
    self.getButtonBDescription(), bindAlways)
  self.bindString(bindingHash("#button_x_description"), proc (): string {.closure, raises: [].} =
    self.getButtonXDescription(), bindAlways)
  self.bindString(bindingHash("#button_y_description"), proc (): string {.closure, raises: [].} =
    self.getButtonYDescription(), bindAlways)
  self.bindString(bindingHash("#button_keyboard_description"), proc (): string {.closure, raises: [].} =
    self.getButtonKeyboardDescription(), bindAlways)
  self.bindBool(bindingHash("#gamepad_helper_visible"), proc (): bool {.closure, raises: [].} =
    self.getGamepadHelperVisible(), bindAlways)
  self.bindBool(bindingHash("#keyboard_helper_visible"), proc (): bool {.closure, raises: [].} =
    self.getKeyboardHelperVisible(), bindAlways)
  self.bindBool(bindingHash("#gesture_control_enabled"), proc (): bool {.closure, raises: [].} =
    self.inputMode == 2, bindAlways)
  self.bindBool(bindingHash("#close_button_visible"), proc (): bool {.closure, raises: [].} =
    self.inputMode != 3, bindAlways)

proc destruct(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_destruct".} =
  ScreenController_destruct(self)

proc tryExit(self: MinecraftScreenController): uint32 {.impl: "minecraftscreencontroller_tryExit".} =
  let self {.cursor.} = self
  if not self.canExit():
    return 0
  case int32(self.exitBehavior)
  of 2:
    self.model.navigateToStartScreen()
  of 1:
    self.displayStandardModalPopup("", "gui.warning.exitGameWarning", ModalScreenButtonMode(0), proc (accepted: bool) {.closure, raises: [].} =
      if accepted:
        self.model.quit())
  of 0:
    self.model.leaveScreen()
  else:
    return 0
  8

proc displayStandardModalPopup(self: MinecraftScreenController, title: string, message: string, buttonMode: ModalScreenButtonMode, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "minecraftscreencontroller_displayStandardModalPopup".} =
  var data = ModalScreenData()
  data.title = title
  data.message = message
  data.buttonMode = buttonMode
  data.firstButton = "gui.ok"
  data.secondButton = "gui.cancel"
  self.displayCustomModalPopup(data, callback)

proc tick(self: MinecraftScreenController): uint32 {.impl: "minecraftscreencontroller_tick".} =
  let pending = self.unk190
  if pending:
    self.unk190 = false
  if not self.isStillValid() or self.leaveScreenRequested:
    self.model.leaveScreen()
  let result = ScreenController_tick(self)
  result or uint32(pending)

proc setSuspendInput(self: MinecraftScreenController, suspend: bool) {.impl: "minecraftscreencontroller_setSuspendInput".} =
  self.model.setSuspendInput(suspend)

proc leaveScreen(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_leaveScreen".} =
  self.leaveScreenRequested = true

proc getInputMode(self: MinecraftScreenController): int32 {.impl: "minecraftscreencontroller_getInputMode".} =
  self.inputMode

proc getHoloUIInputMode(self: MinecraftScreenController): int32 {.impl: "minecraftscreencontroller_getHoloUIInputMode".} =
  self.holoUIInputMode

proc setExitBehavior(self: MinecraftScreenController, behavior: ScreenExitBehavior) {.impl: "minecraftscreencontroller_setExitBehavior".} =
  self.exitBehavior = behavior

proc displayCustomModalPopup(self: MinecraftScreenController, data: ModalScreenData, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "minecraftscreencontroller_displayCustomModalPopup".} =
  if self.controlFactoryCreateCallback == nil or self.controlFactoryDestroyCallback == nil:
    return
  self.modalCallback = callback
  let bag = newUIPropertyBag()
  bag.setProp("name", "popup_dialog")
  var titleText = data.title
  if data.titleParams.len != 0:
    titleText = I18n.get(data.title, data.titleParams)
  bag.setProp("#modal_title_text", titleText)
  var messageText = data.message
  if data.messageParams.len != 0:
    messageText = I18n.get(data.message, data.messageParams)
  bag.setProp("#modal_label_text", messageText)
  bag.setProp("#modal_first_button_text", data.firstButton)
  bag.setProp("#modal_second_button_text", data.secondButton)
  bag.setProp("#buttons_visible", int32(data.buttonMode) != 2)
  bag.setProp("#no_buttons_visible", int32(data.buttonMode) == 2)
  bag.setProp("#single_button_visible", int32(data.buttonMode) == 1)
  bag.setProp("#two_buttons_visible", int32(data.buttonMode) == 0)
  bag.setProp("exclusive", true)
  bag.setProp("control_id", "modal_dialog_popup")
  self.controlFactoryCreateCallback("popup_dialog_factory", bag)
  var screenName = " - " & data.title
  if data.eventName.len == 0:
    if not data.unk30:
      screenName = screenName & (" - " & data.message)
  else:
    screenName = data.eventName
  self.model.fireEventScreenChanged(screenName)

proc isStillValid(self: MinecraftScreenController): bool {.impl: "minecraftscreencontroller_isStillValid".} =
  true

proc getNameId(self: MinecraftScreenController, name: string): int32 {.impl: "minecraftscreencontroller_getNameId".} =
  let registry = self.getNameRegistry()
  if not registry[].hasEntry(name):
    registry[].registerName(name)
  int32(registry[].getNameId(name))

proc getGamepadHelperVisible(self: MinecraftScreenController): bool {.impl: "minecraftscreencontroller_getGamepadHelperVisible".} =
  self.inputMode == 3

proc getKeyboardHelperVisible(self: MinecraftScreenController): bool {.impl: "minecraftscreencontroller_getKeyboardHelperVisible".} =
  self.inputMode == 1

proc getGestureControlEnabled(self: MinecraftScreenController): bool {.impl: "minecraftscreencontroller_getGestureControlEnabled".} =
  self.inputMode == 2

proc getButtonADescription(self: MinecraftScreenController): string {.impl: "minecraftscreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"

proc getButtonBDescription(self: MinecraftScreenController): string {.impl: "minecraftscreencontroller_getButtonBDescription".} =
  "controller.buttonTip.exit"

proc getButtonXDescription(self: MinecraftScreenController): string {.impl: "minecraftscreencontroller_getButtonXDescription".} =
  ""

proc getButtonKeyboardDescription(self: MinecraftScreenController): string {.impl: "minecraftscreencontroller_getButtonKeyboardDescription".} =
  ""

proc getButtonYDescription(self: MinecraftScreenController): string {.impl: "minecraftscreencontroller_getButtonYDescription".} =
  "controller.buttonTip.quick.move"

proc showEduUnownedContentModal(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_showEduUnownedContentModal".} =
  var data = ModalScreenData()
  data.firstButton = "gui.ok"
  data.buttonMode = ModalScreenButtonMode(1)
  data.title = "Content Not Supported"
  data.message = "Content in this world is not supported by Minecraft: Education Edition."
  self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} = discard)

proc showNoWifiModal(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_showNoWifiModal".} =
  self.displayStandardModalPopup("", "disconnectionScreen.nowifi", ModalScreenButtonMode(1), proc (accepted: bool) {.closure, raises: [].} = discard)

proc showLiveMultiplayerModal(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_showLiveMultiplayerModal".} =
  self.displayStandardModalPopup("", "permissions.MultiplayerSessions", ModalScreenButtonMode(1), proc (accepted: bool) {.closure, raises: [].} = discard)

proc attemptSigninOrSignup(self: MinecraftScreenController, callback: proc (a0: pointer) {.closure, raises: [].}) {.impl: "minecraftscreencontroller_attemptSigninOrSignup".} =
  discard

proc handleSignIn(self: MinecraftScreenController, callback: proc (a0: pointer) {.closure, raises: [].}) {.impl: "minecraftscreencontroller_handleSignIn".} =
  discard

proc attemptSignIn(self: MinecraftScreenController, callback: proc (a0: pointer) {.closure, raises: [].}) {.impl: "minecraftscreencontroller_attemptSignIn".} =
  discard

proc attemptAddFriends(self: MinecraftScreenController, callback: proc () {.closure, raises: [].}) {.impl: "minecraftscreencontroller_attemptAddFriends".} =
  discard

proc showFriendFinder(self: MinecraftScreenController, callback: proc () {.closure, raises: [].}) {.impl: "minecraftscreencontroller_showFriendFinder".} =
  discard

proc displayVRRemoveDeviceWarningThenShowAddFriendsUI(self: MinecraftScreenController, callback: proc () {.closure, raises: [].}) {.impl: "minecraftscreencontroller_displayVRRemoveDeviceWarningThenShowAddFriendsUI".} =
  discard

proc showPlayerProfile(self: MinecraftScreenController, xuid: string) {.impl: "minecraftscreencontroller_showPlayerProfile".} =
  discard

proc exportWorld(self: MinecraftScreenController, levelId: string, levelName: string, isTemplate: bool) {.impl: "minecraftscreencontroller_exportWorld".} =
  let settings = self.model.generateFilePickerSettingsForExport(levelId, levelName, isTemplate)
  self.showPickFileDialog(settings, "FileBrowser.Rift.Export", "FileBrowser.Rift.ExportWorld")

proc clearUndockHandler(w: WeakRef[MinecraftScreenController]) {.raises: [].} =
  let self = w.lock()
  if self != nil:
    self.model.getHoloInput().setUndockHandler(nil)

proc showPickFileDialog(self: MinecraftScreenController, settings: FilePickerSettings, a1: string, a2: string) {.impl: "minecraftscreencontroller_showPickFileDialog".} =
  if not self.model.getHoloInput().deviceNeedsToBeRemovedForFilePicker():
    var picked = settings
    self.model.pickFile(picked)
    return
  var data = ModalScreenData()
  data.title = a2
  data.message = a1
  data.firstButton = "gui.back"
  data.buttonMode = ModalScreenButtonMode(1)
  let w = weak(self)
  self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} =
    clearUndockHandler(w))
  self.model.getHoloInput().setUndockHandler(proc () {.closure, raises: [].} =
    let controller = w.lock()
    if controller != nil:
      var picked = settings
      controller.model.pickFile(picked)
      controller.closeModalDialog()
      controller.model.getHoloInput().setUndockHandler(nil))

proc exportWorld(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_exportWorldV2".} =
  let settings = self.model.generateFilePickerSettingsForExport()
  self.showPickFileDialog(settings, "FileBrowser.Rift.Export", "FileBrowser.Rift.ExportWorld")

proc exportScreenshotsToZipFile(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_exportScreenshotsToZipFile".} =
  let settings = self.model.generateFilePickerSettingsForScreenShots()
  if settings.onFilePicked != nil:
    self.showPickFileDialog(settings, "FileBrowser.Rift.ExportPortfolio", "FileBrowser.Rift.FileChooser")

proc showPickCustomSkinDialog(self: MinecraftScreenController, callback: proc (a0: SkinRepositoryPickCustomSkinResult) {.closure, raises: [].}) {.impl: "minecraftscreencontroller_showPickCustomSkinDialog".} =
  if not self.model.getHoloInput().deviceNeedsToBeRemovedForSkinPicker():
    self.model.pickCustomSkin(callback)
    return
  var data = ModalScreenData()
  data.title = "FileBrowser.Rift.SkinChooser"
  data.message = "FileBrowser.Rift.Skin"
  data.firstButton = "gui.back"
  data.buttonMode = ModalScreenButtonMode(1)
  let w = weak(self)
  self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} =
    clearUndockHandler(w))
  self.model.getHoloInput().setUndockHandler(proc () {.closure, raises: [].} =
    let controller = w.lock()
    if controller != nil:
      controller.model.pickCustomSkin(callback)
      controller.closeModalDialog()
      controller.model.getHoloInput().setUndockHandler(nil))

proc onModalEventReceived(self: MinecraftScreenController, accepted: bool): bool {.impl: "minecraftscreencontroller_onModalEventReceived".} =
  if self.controlFactoryDestroyCallback != nil:
    self.controlFactoryDestroyCallback("popup_dialog_factory", "popup_dialog")
  if self.modalCallback == nil:
    return false
  self.modalCallback(accepted)
  self.modalCallback = nil
  true

proc getApprovedLinks(T: typedesc[MinecraftScreenController]): ptr seq[string] {.impl: "minecraftscreencontroller_getApprovedLinks".} =
  addr MinecraftScreenController.approvedLinks

proc closeModalDialog(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_closeModalDialog".} =
  if self.controlFactoryDestroyCallback != nil:
    self.controlFactoryDestroyCallback("popup_dialog_factory", "popup_dialog")

proc launchStore(self: MinecraftScreenController) {.impl: "minecraftscreencontroller_launchStore".} = discard
