import std/tables
import api
import game/achievements/progress
import ui/controllers/controlbindings

proc construct(self: PauseScreenController, model: MinecraftScreenModel) {.impl: "pausescreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a6 = false
  self.unk1a7 = false
  self.mutex = 0
  self.unk1a5 = if self.model.isXBLMultiplayerEnabled(): not self.model.isEduMode() else: false
  self.registerEventHandlers()
  self.registerBindings()

proc registerEventHandlers(self: PauseScreenController) {.impl: "pausescreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonEventHandler(int16(self.getNameId("button.menu_continue")), ButtonState(0), ScreenControllerPreviousButtonStateRequirement(1), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.leaveScreen()
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_settings")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToOptionsScreen(SettingsTabIndex(0), true)
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_quit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToLeaveLevelScreen()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_buy_game")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.purchaseGame()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_invite_players")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToInviteScreen()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_vr_realign")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.recenterVRAlignment()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_achievements")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToAchievementScreen()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.player_profile_card")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =

    UiViewRequest(0))

proc registerBindings(self: PauseScreenController) {.impl: "pausescreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindBool(bindingHash("#is_full_version"), proc (): bool {.closure, raises: [].} =
    not self.model.isTrial(), bindAlways)
  self.bindBool(bindingHash("#is_trial_version"), proc (): bool {.closure, raises: [].} =
    self.model.isTrial(), bindAlways)
  self.bindBool(bindingHash("#achievements_visible"), proc (): bool {.closure, raises: [].} =
    localAchievementsVisible(self.model.isXBLEnabled(), self.model.isTrial()), bindAlways)
  self.bindBool(bindingHash("#invite_button_visible"), proc (): bool {.closure, raises: [].} =
    self.unk1a5, bindAlways)
  self.bindString(bindingHash("#ip_address_text"), proc (): string {.closure, raises: [].} =
    I18n.get("pauseScreen.ipAddress", @[self.model.getIpAddress()]), bindAlways)
  self.bindGridSize(bindingHash("#players_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    (1'i32, int32(self.playerList.len)), bindAlways)
  self.bindStringForCollection(bindingHash("players_collection"), bindingHash("#gamertag"), proc (index: int32): string {.closure, raises: [].} =
    self.playerList[index].unk0, bindAlwaysAt)
  self.bindStringForCollection(bindingHash("players_collection"), bindingHash("#texture"), proc (index: int32): string {.closure, raises: [].} =
    self.playerList[index].unk8, bindAlwaysAt)
  self.bindStringForCollection(bindingHash("players_collection"), bindingHash("#texture_source"), proc (index: int32): string {.closure, raises: [].} =
    ResourceUtil.stringFromPath(ResourceFileSystem(if self.playerList[index].unkd: 0 else: 2)), bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("players_collection"), bindingHash("#gamerpic_visible"), proc (index: int32): bool {.closure, raises: [].} =
    self.unk1a5 and self.model.isPlayerSignedIn() and self.playerList[index].unkc, bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("players_collection"), bindingHash("#local_icon_visible"), proc (index: int32): bool {.closure, raises: [].} =
    not self.model.isPlayerSignedIn() or not self.playerList[index].unkc, bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("players_collection"), bindingHash("#button_disabled"), proc (index: int32): bool {.closure, raises: [].} =
    index == 0 or not self.playerList[index].unkc, bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("players_collection"), bindingHash("#button_enabled"), proc (index: int32): bool {.closure, raises: [].} =
    index != 0 and self.playerList[index].unkc, bindAlwaysAt)

proc destruct(self: PauseScreenController) {.impl: "pausescreencontroller_destruct".} =
  discard

proc handleGameEventNotification(self: PauseScreenController, notification: UiGameEventNotification) {.impl: "pausescreencontroller_handleGameEventNotification".} =
  if (int32(notification) or 1) == 3:
    self.getPlayerLobby()
    if self.unk1a5 and self.model.isSignedIn():
      self.requestPlayerProfiles()
    else:
      self.populatePlayerList()
  ScreenController_handleGameEventNotification(self, notification)

proc getPlayerLobby(self: PauseScreenController) {.impl: "pausescreencontroller_getPlayerLobby".} =
  self.playerLobby = self.model.getLevelPlayerList()

proc requestPlayerProfiles(self: PauseScreenController) {.impl: "pausescreencontroller_requestPlayerProfiles".} =
  discard

proc populatePlayerList(self: PauseScreenController) {.impl: "pausescreencontroller_populatePlayerList".} =
  self.playerList.setLen(0)
  let localId = self.model.getPrimaryLocalPlayerUUID()
  self.addUserToPlayerList()
  for entry in self.playerLobby.values:
    if entry.uuid == localId:
      continue
    var info = PlayerListInfo()
    info.unk0 = entry.name
    if not self.unk1a5:
      info.unkc = false
      info.unk8 = "textures/gui/newgui/Local"
      info.unkd = true
    else:
      info.unkc = self.model.isPlayerOnXboxLive(info.unk0)
      if not info.unkc:
        info.unk8 = "textures/gui/newgui/Local"
        info.unkd = true
      elif info.unk0 notin self.gamerpics:
        info.unk8 = PauseScreenController.defaultGamerpic
        info.unkd = true
      else:
        info.unk8 = self.gamerpics.getOrDefault(info.unk0)
        info.unkd = false
        if not McFile.exists(info.unk8):
          info.unk8 = PauseScreenController.defaultGamerpic
          info.unkd = true
    self.playerList.add info

proc tick(self: PauseScreenController): uint32 {.impl: "pausescreencontroller_tick".} =
  discard MinecraftScreenController_tick(self)
  if self.model.isTrial():
    return 0
  if not self.unk1a6:
    self.unk1a6 = true
    self.getPlayerLobby()
    if self.unk1a5:
      self.requestPlayerProfiles()
    self.populatePlayerList()
  elif self.unk1a7:
    self.copyPlayerDataFromBuffer()
    self.populatePlayerList()
    self.unk1a7 = false
  else:
    return 0
  1

proc initializePlayerList(self: PauseScreenController) {.impl: "pausescreencontroller_initializePlayerList".} =
  self.getPlayerLobby()
  if self.unk1a5:
    self.requestPlayerProfiles()
  self.populatePlayerList()

proc copyPlayerDataFromBuffer(self: PauseScreenController) {.impl: "pausescreencontroller_copyPlayerDataFromBuffer".} =
  threadMutexLock(addr self.mutex)
  self.gamerpics = self.gamerpicsBuffer
  threadMutexUnlock(addr self.mutex)

proc getButtonADescription(self: PauseScreenController): string {.impl: "pausescreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"

proc addUserToPlayerList(self: PauseScreenController) {.impl: "pausescreencontroller_addUserToPlayerList".} =
  var info = PlayerListInfo()
  info.unk0 = if self.model.isSignedIn(): self.model.getCurrentGamertag() else: self.model.getPlayerName()
  info.unk4 = self.model.getCurrentXUID()
  if self.unk1a5:
    info.unkc = self.model.isPlayerOnXboxLive(info.unk0)

  info.unk8 = "textures/gui/newgui/Local"
  info.unkd = true
  self.playerList.add info

proc getButtonXDescription(self: PauseScreenController): string {.impl: "pausescreencontroller_getButtonXDescription".} =
  I18n.get("vr.pausescreen.recenterDevice")

proc getButtonKeyboardDescription(self: PauseScreenController): string {.impl: "pausescreencontroller_getButtonKeyboardDescription".} =
  I18n.get("vr.pausescreen.recenterDeviceKeyboard")
