import api
import game/achievements/progress
import ui/controllers/containerevents

proc construct(self: StartMenuScreenController, model: MinecraftScreenModel) {.impl: "startmenuscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.setExitBehavior(ScreenExitBehavior(1))
  self.signedIn = false
  self.registerEventHandlers()
  self.registerBindings()

proc registerEventHandlers(self: StartMenuScreenController) {.impl: "startmenuscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_play")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToPlayScreen(PlayScreenDefaultTab(0))
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_achievements")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToAchievementScreen()
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_settings")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToOptionsScreen(SettingsTabIndex(0), true)
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_skins")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToSkinPickerScreen()
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_store")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =

    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.xbl_signin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =

    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_invite_notification")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =

    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_buy_game")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =

    UiViewRequest(0))

proc registerBindings(self: StartMenuScreenController) {.impl: "startmenuscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(initStringHash("#version"), proc (): string {.closure, raises: [].} = self.model.getVersionString(), always)
  self.bindString(initStringHash("#development_version"), proc (): string {.closure, raises: [].} = self.model.getDevelopmentVersionString(), always)
  self.bindString(initStringHash("#playername"), proc (): string {.closure, raises: [].} = self.model.getPlayerName(), always)
  self.bindString(initStringHash("#button_a_description"), proc (): string {.closure, raises: [].} = "controller.buttonTip.select", always)
  self.bindString(initStringHash("#button_b_description"), proc (): string {.closure, raises: [].} = "controller.buttonTip.back", always)
  self.bindBool(initStringHash("#sign_in_visible"), proc (): bool {.closure, raises: [].} = self.model.showSignInButton(), always)
  self.bindBool(initStringHash("#feedback_visible"), proc (): bool {.closure, raises: [].} = self.model.isPlayerSignedIn(), always)
  self.bindBool(initStringHash("#signingin_visible"), proc (): bool {.closure, raises: [].} = self.model.signinInProgress(), always)
  self.bindString(initStringHash("#signingin_text"), proc (): string {.closure, raises: [].} = self.unk1b4, always)
  self.bindBool(initStringHash("#realms_notification_visible"), proc (): bool {.closure, raises: [].} = self.unk1a7, always)
  self.bindBool(initStringHash("#trial_game_mode"), proc (): bool {.closure, raises: [].} = self.model.isTrial(), always)
  self.bindBool(initStringHash("#new_offers"), proc (): bool {.closure, raises: [].} = self.unk1b0, always)
  self.bindBool(initStringHash("#achievements_visible"), proc (): bool {.closure, raises: [].} = localAchievementsVisible(self.model.isTrial()), always)

proc destruct(self: StartMenuScreenController) {.impl: "startmenuscreencontroller_destruct".} =
  discard

proc onOpen(self: StartMenuScreenController) {.impl: "startmenuscreencontroller_onOpen".} =
  self.unk1b0 = false

proc handleLicenseChanged(self: StartMenuScreenController) {.impl: "startmenuscreencontroller_handleLicenseChanged".} =
  self.licenseChanged = true

proc getButtonADescription(self: StartMenuScreenController): string {.impl: "startmenuscreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"

proc tick(self: StartMenuScreenController): uint32 {.impl: "startmenuscreencontroller_tick".} =
  result = MinecraftScreenController_tick(self)
  if self.model.isDirty():
    self.model.setIsDirty(false)
    result = result or 1
  if self.licenseChanged:
    self.licenseChanged = false
    result = result or 1

  let signedIn = false
  if self.signedIn != signedIn:
    self.signedIn = signedIn
    self.licenseChanged = true

proc fetchInviteCount(self: StartMenuScreenController) {.impl: "startmenuscreencontroller_fetchInviteCount".} =
  self.unk1a6 = true
