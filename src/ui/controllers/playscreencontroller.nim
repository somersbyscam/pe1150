import api
import game/components/componentstypes
import ui/controllers/controlbindings

proc construct(self: PlayScreenController, model: PlayScreenModel, defaultTab: PlayScreenDefaultTab) {.impl: "playscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.playScreenModel = model

  self.defaultTab = defaultTab
  self.unk1b8 = false
  self.unk1b9 = true
  self.unk1bc = 0
  self.unk1c0 = false
  self.unk1c9 = false
  self.setExitBehavior(ScreenExitBehavior(0))
  self.registerEventHandlers()
  self.registerBindings()

proc networkTypeOf(collectionName: string): NetworkWorldType =
  if collectionName == "friends_network_worlds": NetworkWorldType(3)
  elif collectionName == "lan_network_worlds": NetworkWorldType(1)
  elif collectionName == "servers_network_worlds": NetworkWorldType(2)
  else: NetworkWorldType(0)

proc realmIndexOf(self: PlayScreenController, collectionName: string, index: int32): int32 {.raises: [].} =
  if index < 0:
    return -1
  if index >= self.playScreenModel.getWorldCount(WorldType(2), NetworkWorldType(0)):
    return -1
  if collectionName == "personal_realms":
    return index
  if collectionName == "friends_realms":
    return self.playScreenModel.getPartitionIndex() + index
  -1

proc realmsReady(self: PlayScreenController): bool {.raises: [].} =
  if not self.unk1c0:
    return false
  if not self.playScreenModel.getRealmsFirstFetchComplete():
    return false
  self.playScreenModel.getRealmsStatus() == 0

proc summaryPremiumPackId(summary: LevelSummary): string {.raises: [].} =
  summary.unk34

proc archiverResultCode(outcome: var LevelArchiverResult): int32 {.raises: [].} =
  outcome.code

proc storageOption(self: PlayScreenController): Option {.raises: [].} =
  discard self.model.getOptions()
  Options.mOptions[OptionID(0x10)]

proc registerEventHandlers(self: PlayScreenController) {.impl: "playscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_local_world_create")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    var count = self.playScreenModel.getOptions().getCreateRealmUpsellCount()
    let signedIn = self.playScreenModel.isSignedIn()
    if count < 0 or not signedIn or self.playScreenModel.getPartitionIndex() > 0 or self.playScreenModel.isRealmsDisabledForBeta():
      self.playScreenModel.navigateToCreateWorldScreen(false)
      return UiViewRequest(8)
    count = count - 1
    if count != 0:
      self.playScreenModel.navigateToCreateWorldScreen(false)
    else:
      self.playScreenModel.navigateToCreateWorldUpsellScreen(true, "popup")
      count = -1
    self.playScreenModel.getOptions().setCreateRealmUpsellCount(count)
    Options.save()
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_start_local_world")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let index = self.getCollectionIndex(bag)
    var world = self.playScreenModel.getLocalWorldAtIndex(index)[]
    discard self.startLocalWorld(world)
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_local_world_item_edit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.playScreenModel.navigateToEditWorldScreen(self.getCollectionIndex(bag))
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_network_world_item")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let index = self.getCollectionIndex(bag)
    let networkType = networkTypeOf(self.getCollectionName(bag))
    let world = self.playScreenModel.getNetworkWorldAtIndex(index, networkType)[]
    if not self.playScreenModel.isNetworkEnabled(true):
      self.showNoWifiModal()
      return UiViewRequest(0)
    self.playScreenModel.startNetworkWorld(world, networkType)
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_network_server_world_edit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let index = self.getCollectionIndex(bag)
    let world = self.playScreenModel.getNetworkWorldAtIndex(index, NetworkWorldType(2))
    self.playScreenModel.navigateToAddEditExternalScreen(world[].getExternalServer()[].getId())
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_network_add_external")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.playScreenModel.navigateToAddEditExternalScreen(-1)
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_network_add_friend")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.attemptAddFriends(nil)
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_import_level")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let w = weak(MinecraftScreenController(self))
    let settings = self.playScreenModel.generateFilePickerSettingsForImport(proc (outcome: var LevelArchiverResult) {.closure, raises: [].} =
      let controller = w.lock()
      if controller != nil and archiverResultCode(outcome) == 4:
        controller.showEduUnownedContentModal())
    self.showPickFileDialog(settings, "FileBrowser.Rift.Import", "FileBrowser.Rift.FileChooser")
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_realm_world_trial")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if not self.playScreenModel.getStoreHasRealmsProducts() and not self.playScreenModel.getDevCreateRealmWithoutPurchase():
      self.errorStoreUnavailable()
      return UiViewRequest(0)
    if not self.playScreenModel.isNetworkEnabled(true):
      self.showNoWifiModal()
      return UiViewRequest(0)
    if not self.playScreenModel.isLiveMultiplayerAllowed():
      self.showLiveMultiplayerModal()
      return UiViewRequest(0)
    self.playScreenModel.navigateToCreateRealmUpsellScreen(true, "trial")
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_realms_world_item_edit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.realmIndexOf(name, self.getCollectionIndex(bag))
    if index >= 0:
      self.unk1b8 = true

    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_realms_world_item_remove")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.realmIndexOf(name, self.getCollectionIndex(bag))
    if index >= 0:
      discard self.handleLeaveRealm(index)
      return UiViewRequest(8)
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_start_realms_world")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let name = self.getCollectionName(bag)
    let index = self.realmIndexOf(name, self.getCollectionIndex(bag))
    if index >= 0:
      discard self.handleStartRealm(index)
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_invite_notification")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.playScreenModel.navigateToRealmsPendingInvitesScreen(self.playScreenModel.getPendingInviteCount() > 0)
    UiViewRequest(8))
  self.registerToggleChangeEventHandler(int16(self.getNameId("navigation_tab")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    let fields = toggleFields(data)
    if fields.state:
      self.defaultTab = PlayScreenDefaultTab(fields.index)
      self.model.fireEventScreenChanged("")
    UiViewRequest(0))
  let radios = [("#storage_location_radio_package", 2'i32), ("#storage_location_radio_external", 1'i32)]
  let labels = [(1'i32, "options.filelocation.external"), (2'i32, "options.filelocation.appdata")]
  self.bindBool(bindingHash("#switch_storage_type_enabled"), proc (): bool {.closure, raises: [].} =
    self.storageOption().canModify(), bindAlways)
  self.registerButtonClickHandler(int16(self.getNameId("button.dropdown_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk1c9 = false
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("switch_storage_type")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.unk1c9 = toggleFields(data).state
    UiViewRequest(1))
  self.bindBool(bindingHash("#switch_storage_type"), proc (): bool {.closure, raises: [].} =
    self.unk1c9, bindAlways)
  self.bindString(bindingHash("#switch_storage_type_toggle_label"), proc (): string {.closure, raises: [].} =
    var label = ""
    for (value, text) in labels:
      if self.storageOption().getInt() == value:
        label = text
    I18n.get(label), bindAlways)
  for i in 0 ..< radios.len:

    closureScope:
      let name = radios[i][0]
      let value = radios[i][1]
      self.bindBool(bindingHash(name), proc (): bool {.closure, raises: [].} =
        self.storageOption().getInt() == value, bindAlways)
      self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
        if toggleFields(data).state:
          self.storageOption().set(value)
          when defined(android): Options.save()
          self.playScreenModel.repopulateLocalWorlds()
          self.unk1c9 = false
        UiViewRequest(1))

proc gridOf(count: int32): (int32, int32) =
  if count > 0: (1'i32, count) else: (0'i32, 0'i32)

proc registerBindings(self: PlayScreenController) {.impl: "playscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  let model {.cursor.} = self.playScreenModel
  self.bindStringForCollection(bindingHash("local_worlds"), bindingHash("#local_world_name"), proc (index: int32): string {.closure, raises: [].} =
    model.getLocalWorldAtIndex(index)[].getWorldName(), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("local_worlds"), bindingHash("#local_world_image"), proc (index: int32): string {.closure, raises: [].} =
    let path = model.getLocalWorldAtIndex(index)[].getWorldIconPath()
    if path.len != 0:
      return path
    "textures/gui/newgui/LoadingWorldDemoScreen", bindAlwaysAt)
  self.bindStringForCollection(bindingHash("local_worlds"), bindingHash("#local_world_texture_source"), proc (index: int32): string {.closure, raises: [].} =
    let path = model.getLocalWorldAtIndex(index)[].getWorldIconPath()
    ResourceUtil.stringFromPath(ResourceFileSystem(if path.len == 0: 0 else: 2)), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("local_worlds"), bindingHash("#local_world_date"), proc (index: int32): string {.closure, raises: [].} =
    model.getLocalWorldAtIndex(index)[].getDate(), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("local_worlds"), bindingHash("#local_world_game_mode"), proc (index: int32): string {.closure, raises: [].} =
    model.getLocalWorldAtIndex(index)[].getGameType(), bindAlwaysAt)
  self.bindStringForCollection(bindingHash("local_worlds"), bindingHash("#local_worldfile_size"), proc (index: int32): string {.closure, raises: [].} =
    model.getLocalWorldAtIndex(index)[].getFilesize(), bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("local_worlds"), bindingHash("#world_lock_visible"), proc (index: int32): bool {.closure, raises: [].} =
    let packId = summaryPremiumPackId(model.getLocalWorldAtIndex(index)[].getLevelSummary())
    if packId.len == 0:
      return false
    var key = ""
    not self.model.getContentKey(packId, key), bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("local_worlds"), StringHash(hash: 0x508bc675'u32), proc (index: int32): bool {.closure, raises: [].} =
    int32(model.getLocalWorldAtIndex(index)[].getWorldType()) == 0, bindAlwaysAt)
  self.bindGridSize(bindingHash("#local_world_item_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    gridOf(model.getWorldCount(WorldType(0), NetworkWorldType(0))), bindAlways)
  self.bindString(bindingHash("#world_item_count"), proc (): string {.closure, raises: [].} =
    let count = model.getWorldCount(WorldType(0), NetworkWorldType(0)) + model.getPartitionIndex()
    if count <= 0:
      return ""
    $count, bindAlways)
  self.bindBoolForCollection(bindingHash("local_worlds"), bindingHash("#local_and_cloud_storage_visible"), proc (index: int32): bool {.closure, raises: [].} =
    model.getLocalWorldAtIndex(index)[].hasLocalStorage() and model.getLocalWorldAtIndex(index)[].hasCloudStorage(), bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("local_worlds"), bindingHash("#local_only_storage_visible"), proc (index: int32): bool {.closure, raises: [].} =
    model.getLocalWorldAtIndex(index)[].hasLocalStorage() and not model.getLocalWorldAtIndex(index)[].hasCloudStorage(), bindAlwaysAt)
  self.bindBoolForCollection(bindingHash("local_worlds"), bindingHash("#cloud_only_storage_visible"), proc (index: int32): bool {.closure, raises: [].} =
    not model.getLocalWorldAtIndex(index)[].hasLocalStorage() and model.getLocalWorldAtIndex(index)[].hasCloudStorage(), bindAlwaysAt)
  self.bindBool(bindingHash("#no_local_worlds"), proc (): bool {.closure, raises: [].} =
    model.getWorldCount(WorldType(0), NetworkWorldType(0)) == 0, bindAlways)
  self.bindBool(bindingHash("#no_local_worlds_switch_setting_visible"), proc (): bool {.closure, raises: [].} =
    let platform = AppPlatform.singleton()
    if platform.isFireTV():
      return false
    if platform.getBuildPlatform() == 4:
      return false
    model.getWorldCount(WorldType(0), NetworkWorldType(0)) == 0, bindAlways)
  self.bindBool(bindingHash("#local_worlds_visible"), proc (): bool {.closure, raises: [].} =
    model.getWorldCount(WorldType(0), NetworkWorldType(0)) > 0, bindAlways)
  self.bindStringForAnyCollection(bindingHash("#network_world_header"), proc (name: string, index: int32): string {.closure, raises: [].} =
    model.getNetworkWorldAtIndex(index, networkTypeOf(name))[].getUpdatedHeader())
  self.bindStringForAnyCollection(bindingHash("#network_world_details"), proc (name: string, index: int32): string {.closure, raises: [].} =
    model.getNetworkWorldAtIndex(index, networkTypeOf(name))[].getWorldName())
  self.bindStringForAnyCollection(bindingHash("#network_world_player_count"), proc (name: string, index: int32): string {.closure, raises: [].} =
    model.getNetworkWorldAtIndex(index, networkTypeOf(name))[].getPlayerCount())
  self.bindBoolForAnyCollection(bindingHash("#game_online"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    int32(model.getNetworkWorldAtIndex(index, networkTypeOf(name))[].getStatus()) == 0)
  self.bindBoolForAnyCollection(bindingHash("#game_unavailable"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    int32(model.getNetworkWorldAtIndex(index, networkTypeOf(name))[].getStatus()) == 2)
  self.bindBoolForAnyCollection(bindingHash("#game_offline"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    int32(model.getNetworkWorldAtIndex(index, networkTypeOf(name))[].getStatus()) == 1)
  self.bindGridSize(bindingHash("#friends_network_world_item_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    gridOf(model.getWorldCount(WorldType(1), NetworkWorldType(3))), bindAlways)
  self.bindGridSize(bindingHash("#lan_network_world_item_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    gridOf(model.getWorldCount(WorldType(1), NetworkWorldType(1))), bindAlways)
  self.bindGridSize(bindingHash("#servers_network_world_item_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    gridOf(model.getWorldCount(WorldType(1), NetworkWorldType(2))), bindAlways)
  self.bindString(bindingHash("#friend_world_item_count"), proc (): string {.closure, raises: [].} =
    let servers = model.getWorldCount(WorldType(1), NetworkWorldType(2))
    let lan = model.getWorldCount(WorldType(1), NetworkWorldType(1))
    let friends = model.getWorldCount(WorldType(1), NetworkWorldType(3))
    let realms = model.getWorldCount(WorldType(2), NetworkWorldType(0))
    let count = (realms + lan + servers + friends) - model.getPartitionIndex()
    if count < 1:
      return ""
    $count, bindAlways)
  self.bindBool(bindingHash("#friends_grid_visible"), proc (): bool {.closure, raises: [].} =
    if not model.isLiveMultiplayerAllowed():
      return false
    model.getWorldCount(WorldType(1), NetworkWorldType(3)) > 0, bindAlways)
  self.bindBool(bindingHash("#no_friends_grid_visible"), proc (): bool {.closure, raises: [].} =
    if not model.isLiveMultiplayerAllowed():
      return false
    if model.getWorldCount(WorldType(1), NetworkWorldType(3)) < 1:
      return model.isSignedIn()
    false, bindAlways)
  self.bindBool(bindingHash("#multiplayer_privileges_blocked_visible"), proc (): bool {.closure, raises: [].} =
    not model.isLiveMultiplayerAllowed(), bindAlways)
  self.bindBool(bindingHash("#lan_grid_visible"), proc (): bool {.closure, raises: [].} =
    model.getWorldCount(WorldType(1), NetworkWorldType(1)) > 0, bindAlways)
  self.bindBool(bindingHash("#servers_grid_visible"), proc (): bool {.closure, raises: [].} =
    model.getWorldCount(WorldType(1), NetworkWorldType(2)) > 0, bindAlways)
  self.bindBool(bindingHash("#realms_notification_button_visible"), proc (): bool {.closure, raises: [].} =
    model.isSignedIn() and not model.isRealmsDisabledForBeta(), bindAlways)
  self.bindBool(bindingHash("#realms_notification_button_invisible"), proc (): bool {.closure, raises: [].} =
    not model.isSignedIn() or model.isRealmsDisabledForBeta(), bindAlways)
  self.bindStringForAnyCollection(bindingHash("#realms_world_header"), proc (name: string, index: int32): string {.closure, raises: [].} =
    discard self.realmIndexOf(name, index)
    "")
  self.bindStringForAnyCollection(bindingHash("#realms_world_details"), proc (name: string, index: int32): string {.closure, raises: [].} =
    discard self.realmIndexOf(name, index)
    "")
  self.bindStringForAnyCollection(bindingHash("#realms_world_player_count"), proc (name: string, index: int32): string {.closure, raises: [].} =
    discard self.realmIndexOf(name, index)
    "")
  self.bindBoolForAnyCollection(bindingHash("#realms_game_online"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    discard self.realmIndexOf(name, index)
    false)
  self.bindBoolForAnyCollection(bindingHash("#realms_game_unavailable"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    discard self.realmIndexOf(name, index)
    false)
  self.bindBoolForAnyCollection(bindingHash("#realms_game_offline"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    discard self.realmIndexOf(name, index)
    false)
  self.bindBoolForAnyCollection(bindingHash("#realms_edit_visible"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    discard self.realmIndexOf(name, index)
    false)
  self.bindBoolForAnyCollection(bindingHash("#leave_realm_button_visible"), proc (name: string, index: int32): bool {.closure, raises: [].} =
    discard self.realmIndexOf(name, index)
    false)
  self.bindString(bindingHash("#realms_notification_count"), proc (): string {.closure, raises: [].} =
    $model.getPendingInviteCount(), bindAlways)
  self.bindString(bindingHash("#player_gamertag"), proc (): string {.closure, raises: [].} =
    if model.isSignedIn():
      return model.getCurrentGamertag()
    model.getPlayerName(), bindAlways)
  self.bindBool(bindingHash("#realm_label_visible"), proc (): bool {.closure, raises: [].} =
    if model.getPartitionIndex() <= 0:
      if not model.getOptions().getShowRealmsTrialButtonFromPlayScreen():
        return false
      if not model.isSignedIn():
        return false
    if model.isRealmsDisabledForBeta():
      return false
    self.realmsReady(), bindAlways)
  self.bindBool(bindingHash("#realm_trial_button_visible"), proc (): bool {.closure, raises: [].} =
    if model.getPartitionIndex() != 0:
      return false
    if not model.getOptions().getShowRealmsTrialButtonFromPlayScreen():
      return false
    if not model.isSignedIn():
      return false
    if model.isRealmsDisabledForBeta():
      return false
    self.realmsReady(), bindAlways)
  self.bindBool(bindingHash("#friends_realms_visible"), proc (): bool {.closure, raises: [].} =
    let count = model.getWorldCount(WorldType(2), NetworkWorldType(0))
    if model.getPartitionIndex() < count:
      return not model.isRealmsDisabledForBeta()
    false, bindAlways)
  self.bindBool(bindingHash("#no_friends_realms_visible"), proc (): bool {.closure, raises: [].} =
    let count = model.getWorldCount(WorldType(2), NetworkWorldType(0))
    if count != model.getPartitionIndex():
      return false
    if not model.isLiveMultiplayerAllowed():
      return false
    if not model.isSignedIn():
      return false
    if model.isRealmsDisabledForBeta():
      return false
    self.realmsReady(), bindAlways)
  self.bindGridSize(bindingHash("#friend_realms_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    let partition = model.getPartitionIndex()
    if model.isSignedIn():
      let count = model.getWorldCount(WorldType(2), NetworkWorldType(0))
      if count - partition != 0 and partition <= count:
        return (1'i32, count - partition)
    (0'i32, 0'i32), bindAlways)
  self.bindGridSize(bindingHash("#personal_realms_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    let partition = model.getPartitionIndex()
    let signedIn = model.isSignedIn()
    if partition > 0 and signedIn:
      return (1'i32, partition)
    (0'i32, 0'i32), bindAlways)
  self.bindGridSize(bindingHash("#loading_personal_realms_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    var count = model.getNumberOfOwnedRealms()
    let trial = int32(ord(model.getOptions().getShowRealmsTrialButtonFromPlayScreen()))
    if count < trial:
      count = trial
    (1'i32, count), bindAlways)
  self.bindGridSize(bindingHash("#loading_friends_realms_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    let count = model.getNumberOfFriendsRealms()
    (1'i32, if count > 0: count else: 1'i32), bindAlways)
  self.bindBool(bindingHash("#realms_grids_visible"), proc (): bool {.closure, raises: [].} =
    if not self.realmsReady():
      return false
    not model.isRealmsDisabledForBeta(), bindAlways)
  self.bindBool(bindingHash("#loading_personal_realms_grid_visible"), proc (): bool {.closure, raises: [].} =
    if not model.isSignedIn():
      return false
    if model.isRealmsDisabledForBeta():
      return false
    if self.realmsReady():
      return false
    var count = model.getNumberOfOwnedRealms()
    let trial = int32(ord(model.getOptions().getShowRealmsTrialButtonFromPlayScreen()))
    if count < trial:
      count = trial
    count > 0, bindAlways)
  self.bindBool(bindingHash("#loading_friends_realms_grid_visible"), proc (): bool {.closure, raises: [].} =
    if not model.isSignedIn():
      return false
    if model.isRealmsDisabledForBeta():
      return false
    not self.realmsReady(), bindAlways)
  self.bindBool(bindingHash("#loading_bars_animation_visible"), proc (): bool {.closure, raises: [].} =
    if not self.unk1c0:
      return false
    if self.unk1c4 != 0:
      return false
    not model.getRealmsFirstFetchComplete(), bindAlways)
  self.bindString(bindingHash("#realms_loading_display_message"), proc (): string {.closure, raises: [].} =
    self.getRealmsUnavailableMessage(), bindAlways)

proc destruct(self: PlayScreenController) {.impl: "playscreencontroller_destruct".} =
  discard

proc addStaticScreenVars(self: PlayScreenController, vars: var JsonValue) {.impl: "playscreencontroller_addStaticScreenVars".} =
  vars["$realms_disabled_for_beta"] = toJson(self.playScreenModel.isRealmsDisabledForBeta())
  vars["$local_world_upload"] = toJson(false)
  vars["$default_tab"] = toJson(int32(self.defaultTab))
  ScreenController_addStaticScreenVars(self, vars)

proc onOpen(self: PlayScreenController) {.impl: "playscreencontroller_onOpen".} =
  self.playScreenModel.setForceUpdate()
  self.playScreenModel.refresh(WorldType(0))
  if self.unk1b8:
    self.playScreenModel.refresh(WorldType(2))
    self.unk1b8 = false
  if self.unk1b9:
    self.playScreenModel.refresh(WorldType(3))
    self.unk1b9 = false
  ScreenController_onOpen(self)

proc tick(self: PlayScreenController): uint32 {.impl: "playscreencontroller_tick".} =
  self.playScreenModel.refresh(WorldType(0))
  self.playScreenModel.refresh(WorldType(1))
  var realmsRequest = 0'u32
  if self.isRealmsEnabled():
    realmsRequest = uint32(self.tickRealms())
  uint32(self.playScreenModel.isDirty()) or realmsRequest

proc isRealmsEnabled(self: PlayScreenController): bool {.impl: "playscreencontroller_isRealmsEnabled".} =
  false

proc tickRealms(self: PlayScreenController): bool {.impl: "playscreencontroller_tickRealms".} =
  self.unk1c0 = false
  self.unk1c4 = 0
  let pending = self.unk1ba
  if pending:
    self.unk1ba = false
  pending

proc repopulateLevels(self: PlayScreenController) {.impl: "playscreencontroller_repopulateLevels".} =
  self.playScreenModel.repopulateLocalWorlds()

proc getAdditionalScreenInfo(self: PlayScreenController): string {.impl: "playscreencontroller_getAdditionalScreenInfo".} =
  result = ""
  if int32(self.defaultTab) == 0:
    result.add " - worlds"
  elif int32(self.defaultTab) == 1:
    result.add " - friends"

proc getButtonADescription(self: PlayScreenController): string {.impl: "playscreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"

proc getLocalWorld(self: PlayScreenController, index: int32): ptr LocalWorldInfo {.impl: "playscreencontroller_getLocalWorld".} =
  self.playScreenModel.getLocalWorldAtIndex(index)

proc getRealmWorld(self: PlayScreenController, index: int32): ptr RealmsWorld {.impl: "playscreencontroller_getRealmWorld".} =
  self.playScreenModel.getRealmWorldAtIndex(index)

proc getNetworkWorld(self: PlayScreenController, index: int32, worldType: NetworkWorldType): ptr NetworkWorldInfo {.impl: "playscreencontroller_getNetworkWorld".} =
  self.playScreenModel.getNetworkWorldAtIndex(index, worldType)

proc getLocalWorldGridSize(self: PlayScreenController): (int32, int32) {.impl: "playscreencontroller_getLocalWorldGridSize".} =
  let count = self.playScreenModel.getWorldCount(WorldType(0), NetworkWorldType(0))
  if count > 0:
    return (1'i32, count)
  (0'i32, 0'i32)

proc getLocalWorldsCount(self: PlayScreenController): int32 {.impl: "playscreencontroller_getLocalWorldsCount".} =
  self.playScreenModel.getWorldCount(WorldType(0), NetworkWorldType(0))

proc getNetworkGridSize(self: PlayScreenController, worldType: NetworkWorldType): (int32, int32) {.impl: "playscreencontroller_getNetworkGridSize".} =
  let count = self.playScreenModel.getWorldCount(WorldType(1), worldType)
  if count > 0:
    return (1'i32, count)
  (0'i32, 0'i32)

proc getNetworkWorldsCount(self: PlayScreenController, worldType: NetworkWorldType): int32 {.impl: "playscreencontroller_getNetworkWorldsCount".} =
  self.playScreenModel.getWorldCount(WorldType(1), worldType)

proc getRealmsGridSize(self: PlayScreenController, realmType: RealmType): (int32, int32) {.impl: "playscreencontroller_getRealmsGridSize".} =
  (0'i32, 0'i32)

proc getRealmsWorldsCount(self: PlayScreenController): int32 {.impl: "playscreencontroller_getRealmsWorldsCount".} =
  self.playScreenModel.getWorldCount(WorldType(2), NetworkWorldType(0))

proc getTotalNetworlkWorldCount(self: PlayScreenController): int32 {.impl: "playscreencontroller_getTotalNetworlkWorldCount".} =
  let servers = self.playScreenModel.getWorldCount(WorldType(1), nwtServers)
  let lan = self.playScreenModel.getWorldCount(WorldType(1), nwtLan)
  let friends = self.playScreenModel.getWorldCount(WorldType(1), nwtFriends)
  lan + servers + friends

proc getNetworldWorldTypeFromCollection(self: PlayScreenController, collectionName: string): NetworkWorldType {.impl: "playscreencontroller_getNetworldWorldTypeFromCollection".} =
  if collectionName == "friends_network_worlds": nwtFriends
  elif collectionName == "lan_network_worlds": nwtLan
  elif collectionName == "servers_network_worlds": nwtServers
  else: nwtNone

proc isXBLConnected(self: PlayScreenController): bool {.impl: "playscreencontroller_isXBLConnected".} =
  false

proc isLiveMultiplayerAllowed(self: PlayScreenController): bool {.impl: "playscreencontroller_isLiveMultiplayerAllowed".} =
  false

proc areRealmsFetched(self: PlayScreenController): bool {.impl: "playscreencontroller_areRealmsFetched".} =
  if not self.unk1c0:
    return false
  if not self.playScreenModel.getRealmsFirstFetchComplete():
    return false
  self.playScreenModel.getRealmsStatus() == 0

proc getRealmsUnavailableMessage(self: PlayScreenController): string {.impl: "playscreencontroller_getRealmsUnavailableMessage".} =
  ""

proc handleStartRealm(self: PlayScreenController, index: int32): uint32 {.impl: "playscreencontroller_handleStartRealm".} =
  0

proc handleEditRealm(self: PlayScreenController, index: int32): uint32 {.impl: "playscreencontroller_handleEditRealm".} =
  0

proc handleLeaveRealm(self: PlayScreenController, index: int32): uint32 {.impl: "playscreencontroller_handleLeaveRealm".} =
  0

proc selectLocalWorld(self: PlayScreenController, index: int32): LocalWorldInfo {.impl: "playscreencontroller_selectLocalWorld".} =
  self.playScreenModel.getLocalWorldAtIndex(index)[]

proc selectRemoteWorld(self: PlayScreenController, index: int32, worldType: NetworkWorldType): NetworkWorldInfo {.impl: "playscreencontroller_selectRemoteWorld".} =
  self.playScreenModel.getNetworkWorldAtIndex(index, worldType)[]

proc startLocalWorld(self: PlayScreenController, world: var LocalWorldInfo): uint32 {.impl: "playscreencontroller_startLocalWorld".} =
  self.playScreenModel.startLocalWorld(world)
  0

proc startNetworkWorld(self: PlayScreenController, world: var NetworkWorldInfo, worldType: NetworkWorldType): uint32 {.impl: "playscreencontroller_startNetworkWorld".} =
  if not self.playScreenModel.isNetworkEnabled(true):
    self.showNoWifiModal()
    return 0
  self.playScreenModel.startNetworkWorld(world, worldType)
  8

proc getCollectionIndex(self: PlayScreenController, bag: UIPropertyBag): int32 {.impl: "playscreencontroller_getCollectionIndex".} =
  let json = bag.bag.json
  if json.isNull() or not json.isObject():
    return -1
  let value = json["#collection_index"]
  if not (value.isInt() or value.isUInt()):
    return -1
  value.asInt(0)

proc getCollectionName(self: PlayScreenController, bag: UIPropertyBag): string {.impl: "playscreencontroller_getCollectionName".} =
  let json = bag.bag.json
  if json.isNull() or not json.isObject():
    return ""
  let value = json["#collection_name"]
  if not value.isString():
    return ""
  value.asString("")

proc errorStoreUnavailable(self: PlayScreenController) {.impl: "playscreencontroller_errorStoreUnavailable".} =
  self.displayStandardModalPopup("realmsCreateScreen.createFailed.title", "skins.buy.noConnection", ModalScreenButtonMode(1), proc (ok: bool) {.closure, raises: [].} = discard)

proc getIndexForRealmsCollection(self: PlayScreenController, collectionName: string, index: int32): int32 {.impl: "playscreencontroller_getIndexForRealmsCollection".} =
  if index < 0:
    return -1
  if index >= self.playScreenModel.getWorldCount(WorldType(2), NetworkWorldType(0)):
    return -1
  if collectionName == "personal_realms":
    return index
  if collectionName == "friends_realms":
    return self.playScreenModel.getPartitionIndex() + index
  -1

proc userOwnsRealm(self: PlayScreenController): bool {.impl: "playscreencontroller_userOwnsRealm".} =
  false
