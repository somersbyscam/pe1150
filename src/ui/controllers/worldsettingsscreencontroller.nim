import std/tables
import api
import game/components/componentstypes
import ui/controllers/controlbindings
import ui/controllers/contentaccess

proc collectNewWorldPacks(self: WorldSettingsScreenController, behaviorPacks: var seq[PackIdVersion], resourcePacks: var seq[PackIdVersion]) {.raises: [].} =
  var items: seq[PackContentItem]
  for item in self.levelSource.items:
    items.add asPack(item)
  stdSort(items, proc (a, b: PackContentItem): bool = a.order < b.order)
  for item in items:
    if item.state == 1:
      let identity = item.manifest.getIdentity()
      if int64(item.contentType) == 3:
        resourcePacks.add identity
      else:
        behaviorPacks.add identity

proc removeCopiedPacks(source: PackSource, items: var seq[PackContentItem]) {.raises: [].} =
  let pending = addr items
  source.forEachPackManifest(proc (manifest: PackManifest) {.closure, raises: [].} =
    var kept: seq[PackContentItem]
    for item in pending[]:
      if not (item.manifest.getIdentity() == manifest.getIdentity()):
        kept.add item
    pending[] = kept)
  var kept: seq[PackContentItem]
  for item in items:
    if not (item.manifest.isPremium() or int32(item.manifest.getPackOrigin()) == 1):
      kept.add item
  items = kept

proc modeIs(self: WorldSettingsScreenController, value: int32): bool =
  int32(self.mode) == value

proc construct(self: WorldSettingsScreenController, model: MinecraftScreenModel, a1: bool) {.impl: "worldsettingsscreencontroller_construct".} =
  construct(SettingsScreenControllerBase(self), model)
  self.mode = SettingsScreenMode(if a1: int32(ord(model.isPreGame())) else: 0'i32)
  self.unk200 = ""
  self.unk204 = ""
  self.levelSummary = LevelSummary()
  self.levelData = newLevelData()
  self.contentManager = model.createContentManager()
  self.dlcPreCheckHandler = nil
  self.levelSource = nil
  self.unk32c = false
  self.unk32d = false
  self.unk330 = 0x30c1d93d'u32
  self.init()

proc init(self: WorldSettingsScreenController) {.impl: "worldsettingsscreencontroller_init".} =
  let self {.cursor.} = self
  self.setExitBehavior(ScreenExitBehavior(3))
  if self.modeIs(1):
    self.levelData.setLevelName(I18n.get("createWorldScreen.defaultName"))
    self.levelData.setGameDifficulty(Difficulty(2))
    self.levelData.setGameType(GameType(0))
    var limited = true
    if not self.model.getOptions().getLimitWorldSize():
      limited = WorldSettingsScreenController.noHardwareConcurrency()
    self.levelData.setGenerator(GeneratorType(if limited: 0 else: 1))
    self.levelData.setTime(0)
    self.levelData.setMultiplayerGame(not self.model.isTrial())
    self.levelData.setLANBroadcast(not self.model.isTrial())
    self.levelData.setXBLBroadcast(not self.model.isTrial())
    self.levelData.setCommandsEnabled(self.model.isEduMode())
    if self.levelData.achievementsWillBeDisabledOnLoad():
      self.levelData.disableAchievements()
  elif self.modeIs(2) or self.modeIs(3):
    self.levelData = self.model.getLevelData(self.levelSummary.id)
    self.model.getResourcePackRepository().addWorldResourcePacks(self.model.getLevelBasePath() & "/" & self.levelSummary.id)
  elif not self.model.isPreGame():
    self.levelData = self.model.getLevelData()
    self.unk200 = $cast[int32](self.levelData.getSeed())
  self.levelSource = self.contentManager[].loadContent(self.levelSummary)
  var levelFilter: InvalidPacksFilterGroup
  discard levelFilter.addFilter(PackType(0)).addFilter(PackType(1))
  discard self.contentManager[].loadContent(levelFilter)
  var addonFilter: InvalidPacksFilterGroup
  discard addonFilter.addFilter(PackType(0)).addFilter(PackType(2))
  discard self.contentManager[].loadContent(addonFilter)
  self.registerSubController(newResourcePacksScreenController(self.model, self.mode, self.contentManager[], ContentType(3), levelFilter, "_level"))
  self.setUpCallbacksForBooleanOption("force_user_agreement_level", "#force_user_agreement_level", "#force_user_agreement_level_enabled",
    proc (): bool {.closure, raises: [].} = self.model.isPreGame(),
    proc (): bool {.closure, raises: [].} = self.levelData.isTexturepacksRequired(),
    proc (value: bool) {.closure, raises: [].} = self.levelData.setTexturepacksRequired(value))
  self.registerSubController(newResourcePacksScreenController(self.model, self.mode, self.contentManager[], ContentType(4), addonFilter, "_addon"))
  self.setUpCallbacksForBooleanOption("force_user_agreement_addon", "#force_user_agreement_addon", "#force_user_agreement_addon_enabled",
    proc (): bool {.closure, raises: [].} = self.model.isPreGame(),
    proc (): bool {.closure, raises: [].} = self.levelData.isTexturepacksRequired(),
    proc (value: bool) {.closure, raises: [].} = self.levelData.setTexturepacksRequired(value))
  self.registerControllerCallbacks()
  self.unk204 = self.levelSummary.iconPath

proc construct(self: WorldSettingsScreenController, model: MinecraftScreenModel, levelSummary: LevelSummary, a2: bool) {.impl: "worldsettingsscreencontroller_constructV2".} =
  construct(SettingsScreenControllerBase(self), model)
  if a2 and model.isPreGame():
    self.mode = SettingsScreenMode(2)
  else:
    self.mode = SettingsScreenMode(int32(ord(model.isPreGame())) * 3)
  self.unk200 = $levelSummary.seed
  self.unk204 = ""
  self.levelSummary = levelSummary
  self.levelData = newLevelData()
  self.contentManager = model.createContentManager()
  self.dlcPreCheckHandler = nil
  self.levelSource = nil
  self.unk32c = false
  self.unk32d = false
  self.unk330 = 0x30c1d93d'u32
  self.init()

proc destruct(self: WorldSettingsScreenController) {.impl: "worldsettingsscreencontroller_destruct".} =
  SettingsScreenControllerBase_destruct(self)

proc onOpen(self: WorldSettingsScreenController) {.impl: "worldsettingsscreencontroller_onOpen".} =
  ScreenController_onOpen(self)
  if self.unk32c:
    self.unk32c = false
    if not self.model.isPreGame():
      self.levelData = self.model.getLevelData()
    else:
      self.levelData = self.model.getLevelData(self.levelSummary.id)

proc noHardwareConcurrency(T: typedesc[WorldSettingsScreenController]): bool {.impl: "worldsettingsscreencontroller_noHardwareConcurrency".} =
  threadHardwareConcurrency() < 2

proc addStaticScreenVars(self: WorldSettingsScreenController, vars: var JsonValue) {.impl: "worldsettingsscreencontroller_addStaticScreenVars".} =
  if self.levelData.getPremiumTemplatePackId().len == 0:
    let slot = addr vars.mget("$export_disabled")
    assign(slot[], toJson(false))
  else:
    var key = ""
    let slot = addr vars.mget("$export_disabled")
    var disabled = true
    if self.model.getContentKey(self.levelData.getPremiumTemplatePackId(), key):
      disabled = key.len == 0
    assign(slot[], toJson(disabled))
  let slot = addr vars.mget("$export_template_disabled")
  assign(slot[], toJson(true))

proc registerControllerCallbacks(self: WorldSettingsScreenController) {.impl: "worldsettingsscreencontroller_registerControllerCallbacks".} =
  let self {.cursor.} = self
  let accept = proc (text: string): bool {.closure, raises: [].} = true
  if self.modeIs(3):
    self.bindString(bindingHash("#dialog_title"), proc (): string {.closure, raises: [].} =
      let levelName =
        if not self.modeIs(0): self.levelData.getLevelName()
        elif self.model.isPreGame(): ""
        else: self.model.getClientModel().getLevelName()
      I18n.get("createWorldScreen.editTitleFormat", @[levelName]), bindAlways)
    self.registerButtonClickHandler(int16(self.getNameId("button.menu_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
      self.saveWorld()
      if self.model.isPreGame():
        for source in self.contentManager[].getSources():
          source.save()

      if not self.copyResourcePacks(nil):
        self.model.leaveScreen()
      UiViewRequest(0))
  elif self.modeIs(2):
    self.registerButtonClickHandler(int16(self.getNameId("button.menu_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
      discard self.deleteWorld()
      UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("play_world_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.playWorld()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("create_world_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.createWorld()
    UiViewRequest(0))
  self.bindString(bindingHash("#world_texture_name"), proc (): string {.closure, raises: [].} =
    if self.unk204.len == 0:
      return "textures/gui/newgui/CreateNewWorld"
    self.unk204, bindAlways)
  self.bindString(bindingHash("#world_texture_locationtype"), proc (): string {.closure, raises: [].} =
    ResourceUtil.stringFromPath(ResourceFileSystem(if self.unk204.len != 0: 2 else: 0)), bindAlways)
  self.bindBool(bindingHash("#achievment_warning_visible"), proc (): bool {.closure, raises: [].} =

    self.achievementsWillBeDisabledOnLoad(), bindAlways)
  self.bindString(bindingHash("#achievement_warning_text"), proc (): string {.closure, raises: [].} =
    if self.hasAchievementsDisabled():
      return I18n.get("options.achievementsDisabled")
    if self.achievementsWillBeDisabledOnLoad():
      return I18n.get("options.achievementsDisabled.onLoad")
    I18n.get("options.achievementsDisabled.notSignedIn"), bindAlways)
  self.setupCallbacksForStringOption("world_name_text_box", "#world_name", "#world_name_enabled",
    proc (): bool {.closure, raises: [].} = self.model.isPreGame(),
    proc (): string {.closure, raises: [].} = self.getWorldName(),
    proc (text: string) {.closure, raises: [].} = self.setWorldName(text),
    accept, accept)
  self.setUpCallbacksForDropdownOption("world_difficulty_dropdown", "#world_difficulty_dropdown_toggle_label",
    {"#world_difficulty_radio_peaceful": 0'i32, "#world_difficulty_radio_easy": 1'i32, "#world_difficulty_radio_normal": 2'i32, "#world_difficulty_radio_hard": 3'i32}.toHashMap,
    {0'i32: "options.difficulty.peaceful", 1'i32: "options.difficulty.easy", 2'i32: "options.difficulty.normal", 3'i32: "options.difficulty.hard"}.toHashMap,
    "#world_difficulty_dropdown_enabled",
    proc (): bool {.closure, raises: [].} = self.isNotClientOrTrial(),
    proc (): int32 {.closure, raises: [].} = self.getDifficulty(),
    proc (value: int32) {.closure, raises: [].} = self.setDifficulty(value))
  let gameModeLabels = {1'i32: "createWorldScreen.gameMode.creative", 0'i32: "createWorldScreen.gameMode.survival", 2'i32: "createWorldScreen.gameMode.adventure"}.toHashMap
  self.setUpCallbacksForDropdownOption("world_game_mode_dropdown", "#world_game_mode_dropdown_toggle_label",
    {"#world_game_mode_radio_survival": 0'i32, "#world_game_mode_radio_creative": 1'i32, "#world_game_mode_radio_adventure": 2'i32}.toHashMap,
    gameModeLabels,
    "#world_game_mode_dropdown_enabled",
    proc (): bool {.closure, raises: [].} = self.isWorldGameModeEnabled(),
    proc (): int32 {.closure, raises: [].} = self.getWorldGameMode(),
    proc (value: int32) {.closure, raises: [].} = self.setWorldGameMode(value))
  self.setUpCallbacksForDropdownOption("player_game_mode_dropdown", "#player_game_mode_dropdown_toggle_label",
    {"#player_game_mode_radio_survival": 0'i32, "#player_game_mode_radio_creative": 1'i32, "#player_game_mode_radio_adventure": 2'i32}.toHashMap,
    gameModeLabels,
    "#player_game_mode_dropdown_enabled",
    proc (): bool {.closure, raises: [].} = self.isPlayerGameModeEnabled(),
    proc (): int32 {.closure, raises: [].} = self.getPlayerGameMode(),
    proc (value: int32) {.closure, raises: [].} = self.setPlayerGameMode(value))
  self.bindBool(bindingHash("#player_game_mode_dropdown_visible"), proc (): bool {.closure, raises: [].} =
    self.isPlayerGameModeEnabled(), bindAlways)
  self.setupCallbacksForStringOption("world_seed_text_box", "#world_seed", "#world_seed_enabled",
    proc (): bool {.closure, raises: [].} = self.isWorldSeedEnabled(),
    proc (): string {.closure, raises: [].} = self.unk200,
    proc (text: string) {.closure, raises: [].} = self.unk200 = text,
    accept, accept)
  self.setUpCallbacksForDropdownOption("world_type_dropdown", "#world_type_dropdown_toggle_label",
    {"#world_type_radio_flat": 2'i32, "#world_type_radio_infinite": 1'i32, "#world_type_radio_old": 0'i32}.toHashMap,
    {1'i32: "generator.infinite", 2'i32: "generator.flat", 0'i32: "generator.old"}.toHashMap,
    "#world_type_dropdown_enabled",
    proc (): bool {.closure, raises: [].} = self.modeIs(1),
    proc (): int32 {.closure, raises: [].} = self.getWorldType(),
    proc (value: int32) {.closure, raises: [].} = self.setWorldType(value))
  self.bindBool(bindingHash("#show_world_type_options"), proc (): bool {.closure, raises: [].} =
    if not self.model.getOptions().getLimitWorldSize():
      return true
    self.getWorldType() != 0, bindAlways)
  self.registerButtonClickHandler(int16(self.getNameId("convert_to_infinite_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.makeWorldInfinite()
    UiViewRequest(0))
  self.bindBool(bindingHash("#show_convert_to_infinite_button"), proc (): bool {.closure, raises: [].} =
    if not self.modeIs(3):
      return false
    if int32(self.levelData.getGenerator()) != 0:
      return false
    if self.model.getOptions().getLimitWorldSize():
      return false
    not self.model.isTrial(), bindAlways)
  self.setUpCallbacksForBooleanOption("always_day", "#always_day", "#always_day_enabled",
    proc (): bool {.closure, raises: [].} = self.isAlwaysDayEnabled(),
    proc (): bool {.closure, raises: [].} = self.getAlwaysDay(),
    proc (value: bool) {.closure, raises: [].} = self.setAlwaysDay(value))
  self.setUpCallbacksForBooleanOption("allow_cheats", "#allow_cheats", "#allow_cheats_enabled",
    proc (): bool {.closure, raises: [].} = self.isNotClientOrTrial(),
    proc (): bool {.closure, raises: [].} = self.getAllowCheats(),
    proc (value: bool) {.closure, raises: [].} = self.setAllowCheats(value))
  self.registerButtonClickHandler(int16(self.getNameId("export_world_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.exportWorld()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("export_template_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.exportTemplate()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("delete_world_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.deleteWorld()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("choose_ugc_level_seed")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.chooseUGCLevelSeed()
    UiViewRequest(0))
  self.setUpCallbacksForBooleanOption("multiplayer_game", "#multiplayer_game", "#multiplayer_game_enabled",
    proc (): bool {.closure, raises: [].} = self.isMultiplayerEnabled(),
    proc (): bool {.closure, raises: [].} = self.levelData.isMultiplayerGame(),
    proc (value: bool) {.closure, raises: [].} = self.setMultiplayer(value))
  self.setUpCallbacksForBooleanOption("server_visible", "#server_visible", "#server_visibility_enabled",
    proc (): bool {.closure, raises: [].} = self.isServerVisibilityEnabled(),
    proc (): bool {.closure, raises: [].} = self.levelData.hasLANBroadcast(),
    proc (value: bool) {.closure, raises: [].} = self.setServerVisible(value))
  self.bindBool(bindingHash("#can_be_server_visible"), proc (): bool {.closure, raises: [].} =
    self.levelData.isMultiplayerGame(), bindAlways)
  self.setUpCallbacksForBooleanOption("xboxlive_visible", "#xboxlive_visible", "#xboxlive_visibility_enabled",
    proc (): bool {.closure, raises: [].} = self.isXboxLiveVisibilityEnabled(),
    proc (): bool {.closure, raises: [].} = self.levelData.hasXBLBroadcast(),
    proc (value: bool) {.closure, raises: [].} = self.setXboxLiveVisible(value))
  self.bindBool(bindingHash("#can_be_xboxlive_visible"), proc (): bool {.closure, raises: [].} =
    if not self.model.isSignedIn():
      return false
    self.levelData.isMultiplayerGame(), bindAlways)

proc isNotClientOrTrial(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_isNotClientOrTrial".} =
  if self.model.isMultiPlayerClient():
    return false
  not self.model.isTrial()

proc achievementsWillBeDisabledOnLoad(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_achievementsWillBeDisabledOnLoad".} =
  if not self.model.isPreGame():
    return self.model.getClientModel().achievementsWillBeDisabledOnLoad()
  self.levelData.achievementsWillBeDisabledOnLoad()

proc hasAchievementsDisabled(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_hasAchievementsDisabled".} =
  if not self.model.isPreGame():
    return self.model.getClientModel().hasAchievementsDisabled()
  self.levelData.hasAchievementsDisabled()

proc getWorldName(self: WorldSettingsScreenController): string {.impl: "worldsettingsscreencontroller_getWorldName".} =
  if self.modeIs(0):
    if not self.model.isPreGame():
      return self.model.getClientModel().getLevelName()
    return ""
  self.levelData.getLevelName()

proc setWorldName(self: WorldSettingsScreenController, name: string) {.impl: "worldsettingsscreencontroller_setWorldName".} =
  if not self.modeIs(0):
    self.levelData.setLevelName(name)

proc getDifficulty(self: WorldSettingsScreenController): int32 {.impl: "worldsettingsscreencontroller_getDifficulty".} =
  if self.modeIs(0):
    if not self.model.isPreGame():
      return int32(self.model.getClientModel().getGameDifficulty())
    discard self.model.getOptions()
    return Options.mOptions[OptionID(1)].getInt()
  int32(self.levelData.getGameDifficulty())

proc setDifficulty(self: WorldSettingsScreenController, difficulty: int32) {.impl: "worldsettingsscreencontroller_setDifficulty".} =
  if self.modeIs(0):
    if not self.model.isPreGame():
      if not self.model.isMultiPlayerClient():
        self.model.sendSetDifficultyPacket(Difficulty(difficulty))
  else:
    self.levelData.setGameDifficulty(Difficulty(difficulty))

proc isWorldGameModeEnabled(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_isWorldGameModeEnabled".} =
  if not self.model.isPreGame():
    return false
  not self.model.isTrial()

proc getWorldGameMode(self: WorldSettingsScreenController): int32 {.impl: "worldsettingsscreencontroller_getWorldGameMode".} =
  if self.modeIs(0):
    if not self.model.isPreGame():
      return int32(self.model.getClientModel().getGameType())
    return -1
  int32(self.levelData.getGameType())

proc setWorldGameMode(self: WorldSettingsScreenController, gameMode: int32) {.impl: "worldsettingsscreencontroller_setWorldGameMode".} =
  let w = weak(MinecraftScreenController(self))
  let callback = proc (accepted: bool) {.closure, raises: [].} =
    let controller = WorldSettingsScreenController(w.lock())
    if controller != nil and accepted:
      controller.setWorldGameModeHelper(gameMode)
  if gameMode == 1 and not self.achievementsWillBeDisabledOnLoad():
    self.confirmationNoAchievementsDialog(callback)
  else:
    self.setWorldGameModeHelper(gameMode)

proc setWorldGameModeHelper(self: WorldSettingsScreenController, gameMode: int32) {.impl: "worldsettingsscreencontroller_setWorldGameModeHelper".} =
  if not self.modeIs(0):
    if gameMode == 0 and self.modeIs(1):
      if int32(self.levelData.getGenerator()) == 2:
        self.levelData.setGenerator(GeneratorType(1))
    self.levelData.setGameType(GameType(gameMode))
    if gameMode == 1:
      self.setAllowCheatsHelper(true)
      self.levelData.disableAchievements()

proc setAllowCheatsHelper(self: WorldSettingsScreenController, allow: bool) {.impl: "worldsettingsscreencontroller_setAllowCheatsHelper".} =
  if self.modeIs(0):
    if not self.model.isPreGame() and not self.model.isMultiPlayerClient():
      self.model.getClientModel().setCommandsEnabled(allow)
      if allow:
        self.model.getClientModel().disableAchievements()
        return
    elif allow:
      return
  else:
    self.levelData.setCommandsEnabled(allow)
    if allow:
      self.levelData.disableAchievements()
      return
  var alwaysDay = false
  if self.modeIs(0):
    if self.model.isPreGame():
      return
    alwaysDay = self.model.getClientModel().isAlwaysDay()
  else:
    alwaysDay = self.levelData.isAlwaysDay()
  if alwaysDay:
    self.setAlwaysDay(false)

proc isPlayerGameModeEnabled(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_isPlayerGameModeEnabled".} =
  if self.model.isTrial():
    return false
  if self.model.isPreGame():
    return false
  if self.modeIs(0):
    if not self.model.isPreGame():
      if not self.model.getClientModel().hasCommandsEnabled():
        return false
  elif not self.levelData.hasCommandsEnabled():
    return false
  int32(self.model.getPlayerCommandPermissionLevel()) != 0

proc getAllowCheats(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_getAllowCheats".} =
  if self.modeIs(0):
    if not self.model.isPreGame():
      return self.model.getClientModel().hasCommandsEnabled()
    return true
  self.levelData.hasCommandsEnabled()

proc getPlayerGameMode(self: WorldSettingsScreenController): int32 {.impl: "worldsettingsscreencontroller_getPlayerGameMode".} =
  int32(self.model.getPlayerGameType())

proc setPlayerGameMode(self: WorldSettingsScreenController, gameMode: int32) {.impl: "worldsettingsscreencontroller_setPlayerGameMode".} =
  let w = weak(self.model)
  let callback = proc (accepted: bool) {.closure, raises: [].} =
    let model = w.lock()
    if model != nil and accepted:
      model.setPlayerGameType(GameType(gameMode))
  if gameMode == 1 and not self.achievementsWillBeDisabledOnLoad():
    self.confirmationNoAchievementsDialog(callback)
  else:
    self.model.setPlayerGameType(GameType(gameMode))

proc isWorldSeedEnabled(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_isWorldSeedEnabled".} =
  if not self.modeIs(1):
    return false
  if not self.model.isPreGame():
    return false
  not self.model.isTrial()

proc getWorldType(self: WorldSettingsScreenController): int32 {.impl: "worldsettingsscreencontroller_getWorldType".} =
  if self.modeIs(0):
    if not self.model.isPreGame():
      return int32(self.model.getClientModel().getGenerator())
    return 5
  int32(self.levelData.getGenerator())

proc setWorldType(self: WorldSettingsScreenController, worldType: int32) {.impl: "worldsettingsscreencontroller_setWorldType".} =
  let w = weak(MinecraftScreenController(self))
  let callback = proc (accepted: bool) {.closure, raises: [].} =
    let controller = WorldSettingsScreenController(w.lock())
    if controller != nil and accepted:
      controller.setWorldTypeHelper(worldType)
  if worldType == 2 and not self.achievementsWillBeDisabledOnLoad():
    self.confirmationNoAchievementsDialog(callback)
  else:
    self.setWorldTypeHelper(worldType)

proc setWorldTypeHelper(self: WorldSettingsScreenController, worldType: int32) {.impl: "worldsettingsscreencontroller_setWorldTypeHelper".} =
  if self.modeIs(1):
    if not self.model.isTrial():
      if worldType == 2:
        self.levelData.setGameType(GameType(1))
        self.setAllowCheatsHelper(true)
        self.levelData.disableAchievements()
      self.levelData.setGenerator(GeneratorType(worldType))

proc isAlwaysDayEnabled(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_isAlwaysDayEnabled".} =
  if self.modeIs(0):
    if not self.model.isPreGame():
      if not self.model.getClientModel().hasCommandsEnabled():
        return false
  elif not self.levelData.hasCommandsEnabled():
    return false
  if self.model.isMultiPlayerClient():
    return false
  not self.model.isTrial()

proc getAlwaysDay(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_getAlwaysDay".} =
  if self.modeIs(0):
    if not self.model.isPreGame():
      return self.model.getClientModel().isAlwaysDay()
    return false
  self.levelData.isAlwaysDay()

proc setAlwaysDay(self: WorldSettingsScreenController, alwaysDay: bool) {.impl: "worldsettingsscreencontroller_setAlwaysDay".} =
  if self.modeIs(0):
    if not self.model.isPreGame() and not self.model.isMultiPlayerClient():
      let origin = self.model.getClientModel().makeInternalCommandOrigin()
      var error = ""
      let command = "/daylock " & (if alwaysDay: "true" else: "false")
      if origin != nil:
        let outcome = self.model.getCommands()[].requestCommandExecution(origin, command, error)
        discard outcome.isSuccess()
  else:
    if alwaysDay:
      self.levelData.setTime(5000)
    discard self.levelData.getGameRules2().setRule(GameRules.DO_DAYLIGHT_CYCLE, not alwaysDay, false)

proc setAllowCheats(self: WorldSettingsScreenController, allow: bool) {.impl: "worldsettingsscreencontroller_setAllowCheats".} =
  let w = weak(MinecraftScreenController(self))
  let callback = proc (accepted: bool) {.closure, raises: [].} =
    let controller = WorldSettingsScreenController(w.lock())
    if controller != nil and accepted:
      controller.setAllowCheatsHelper(allow)
  if not self.achievementsWillBeDisabledOnLoad() and allow:
    self.confirmationNoAchievementsDialog(callback)
  else:
    self.setAllowCheatsHelper(allow)

proc isMultiplayerEnabled(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_isMultiplayerEnabled".} =
  if self.model.isMultiPlayerClient():
    return false
  if self.model.isTrial():
    return false
  if self.modeIs(0):
    discard self.model.getOptions()
    return Options.mOptions[OptionID(0x8e)].canModify()
  true

proc getMultiplayer(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_getMultiplayer".} =
  self.levelData.isMultiplayerGame()

proc setMultiplayer(self: WorldSettingsScreenController, multiplayer: bool) {.impl: "worldsettingsscreencontroller_setMultiplayer".} =
  if self.modeIs(0):
    if not self.model.isPreGame() and not self.model.isMultiPlayerClient():
      discard self.model.getOptions()
      cast[BoolOption](Options.mOptions[OptionID(0x8e)]).set(multiplayer)
  else:
    self.levelData.setMultiplayerGame(multiplayer)
    if not multiplayer:
      self.levelData.setLANBroadcast(false)
      self.levelData.setXBLBroadcast(false)

proc isServerVisibilityEnabled(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_isServerVisibilityEnabled".} =
  if self.model.isMultiPlayerClient():
    return false
  if self.model.isTrial():
    return false
  if not self.modeIs(0) and self.levelData.isMultiplayerGame():
    return true
  discard self.model.getOptions()
  Options.mOptions[OptionID(4)].canModify()

proc getServerVisible(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_getServerVisible".} =
  self.levelData.hasLANBroadcast()

proc setServerVisible(self: WorldSettingsScreenController, visible: bool) {.impl: "worldsettingsscreencontroller_setServerVisible".} =
  if self.modeIs(0):
    if self.model.isPreGame():
      return
    if self.model.isMultiPlayerClient():
      return
  else:
    self.levelData.setLANBroadcast(visible)
  discard self.model.getOptions()
  cast[BoolOption](Options.mOptions[OptionID(4)]).set(visible)

proc isXboxLiveVisibilityEnabled(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_isXboxLiveVisibilityEnabled".} =
  if self.model.isMultiPlayerClient():
    return false
  if self.model.isTrial():
    return false
  if not self.modeIs(0) and self.levelData.isMultiplayerGame():
    return true
  discard self.model.getOptions()
  Options.mOptions[OptionID(5)].canModify()

proc getXboxLiveVisible(self: WorldSettingsScreenController): bool {.impl: "worldsettingsscreencontroller_getXboxLiveVisible".} =
  self.levelData.hasXBLBroadcast()

proc setXboxLiveVisible(self: WorldSettingsScreenController, visible: bool) {.impl: "worldsettingsscreencontroller_setXboxLiveVisible".} =
  if self.modeIs(0):
    if not self.model.isPreGame() and not self.model.isMultiPlayerClient():
      discard self.model.getOptions()
      cast[BoolOption](Options.mOptions[OptionID(5)]).set(visible)
  else:
    self.levelData.setXBLBroadcast(visible)

proc saveWorld(self: WorldSettingsScreenController) {.impl: "worldsettingsscreencontroller_saveWorld".} =
  if (cast[uint32](int32(self.mode)) and 0xfffffffe'u32) != 2:
    return
  let trimmed = Util.stringTrim(self.levelData.getLevelName())
  self.levelData.setLevelName(trimmed)
  if trimmed.len == 0:
    self.levelData.setLevelName(self.levelSummary.name)
  elif trimmed != self.levelSummary.name:
    if not self.model.renameLevel(self.levelSummary.id, trimmed):
      self.levelData.setLevelName(self.levelSummary.name)
    else:
      self.levelSummary.name = self.levelData.getLevelName()
  self.model.saveLevelData(self.levelSummary.id, self.levelData)

proc copyResourcePacks(self: WorldSettingsScreenController, callback: proc () {.closure, raises: [].}): bool {.impl: "worldsettingsscreencontroller_copyResourcePacks".} =
  var items: seq[PackContentItem]
  for item in self.levelSource.items:
    if asPack(item).state == 1:
      items.add asPack(item)
  let resourceSource = newDirectoryPackSource(self.contentManager[].getWorldResourceFolder(self.levelSummary.id), PackType(1), PackOrigin(2), initHashMap[string, string]())
  discard resourceSource.load(self.model.getPackManifestFactory()[], self.model.getEntitlementManager())
  let behaviorSource = newDirectoryPackSource(self.contentManager[].getWorldBehaviorFolder(self.levelSummary.id), PackType(2), PackOrigin(2), initHashMap[string, string]())
  discard behaviorSource.load(self.model.getPackManifestFactory()[], self.model.getEntitlementManager())
  removeCopiedPacks(resourceSource, items)
  removeCopiedPacks(behaviorSource, items)
  if items.len != 0:
    self.model.navigateToModalProgressScreen("resource_packs_copy_on_use", newResourcePackCopyProgressHandler(self.levelSummary.id, callback), false)
    return true
  false

proc playWorld(self: WorldSettingsScreenController): uint32 {.impl: "worldsettingsscreencontroller_playWorld".} =
  if self.modeIs(3):
    self.saveWorld()
    for source in self.contentManager[].getSources():
      source.save()

    let w = weak(MinecraftScreenController(self))
    let copied = self.copyResourcePacks(proc () {.closure, raises: [].} =
      let controller = WorldSettingsScreenController(w.lock())
      if controller != nil:
        controller.model.startLocalServer(controller.levelSummary))
    if not copied:
      self.model.startLocalServer(self.levelSummary)
  0

proc createWorld(self: WorldSettingsScreenController): uint32 {.impl: "worldsettingsscreencontroller_createWorld".} =
  discard self.levelData.getLevelName()
  if self.unk32d:
    return 0
  self.unk32d = true
  if self.modeIs(2):
    self.saveWorld()
    for source in self.contentManager[].getSources():
      source.save()

    let w = weak(MinecraftScreenController(self))
    let finish = proc () {.closure, raises: [].} =
      let controller = WorldSettingsScreenController(w.lock())
      if controller != nil:
        controller.model.getEventing().fireEventWorldGenerated(controller.levelSummary.id, initLevelSettings(), true)
        controller.model.startLocalServer(controller.levelSummary)
    if not self.copyResourcePacks(finish):
      finish()
    return 0
  if not self.modeIs(1):
    return 0
  var seed = self.unk330
  if not self.model.isTrial():
    seed = LevelSettings.parseSeedString(self.unk200, Level.createRandomSeed())
  let gameType = self.levelData.getGameType()
  let difficulty = self.levelData.getGameDifficulty()
  let generator = self.levelData.getGenerator()
  let time = self.levelData.getTime()
  let eduWorld = self.model.isEduMode()
  let multiplayer = self.levelData.isMultiplayerGame()
  let lanBroadcast = self.levelData.hasLANBroadcast()
  let xblBroadcast = self.levelData.hasXBLBroadcast()
  let commands = self.levelData.hasCommandsEnabled()
  let texturepacksRequired = self.levelData.isTexturepacksRequired()
  let rules = self.levelData.getGameRules2()
  var settings = initLevelSettings(seed, gameType, difficulty, DimensionId(0), generator, BlockPos.MIN, false, time, eduWorld, 0.0'f32, 0.0'f32, multiplayer, lanBroadcast, xblBroadcast, commands, texturepacksRequired, rules)
  var behaviorPacks: seq[PackIdVersion]
  var resourcePacks: seq[PackIdVersion]
  self.collectNewWorldPacks(behaviorPacks, resourcePacks)
  settings.setNewWorldBehaviorPackIdentities(behaviorPacks)
  settings.setNewWorldResourcePackIdentities(resourcePacks)

  self.model.startLocalServer(self.levelData.getLevelName(), settings)
  0

proc makeWorldInfinite(self: WorldSettingsScreenController): uint32 {.impl: "worldsettingsscreencontroller_makeWorldInfinite".} =
  if self.modeIs(3):
    if not self.model.isTrial():
      self.saveWorld()
      self.unk32c = true
      self.model.navigateToMakeInfiniteScreen(self.levelSummary, self.levelData.getStorageVersion())
  0

proc exportWorld(self: WorldSettingsScreenController): uint32 {.impl: "worldsettingsscreencontroller_exportWorld".} =
  if cast[uint32](int32(self.mode) - 1) > 1'u32:
    if not self.model.isTrial():
      self.saveWorld()
      if self.modeIs(3):
        MinecraftScreenController(self).exportWorld(self.levelSummary.id, self.levelSummary.name, false)
      else:
        MinecraftScreenController(self).exportWorld()
      self.model.triggerWorldExportedTelemetry(int64(self.levelSummary.seed), self.levelSummary.sizeOnDisk)
  0

proc exportTemplate(self: WorldSettingsScreenController): uint32 {.impl: "worldsettingsscreencontroller_exportTemplate".} =
  self.saveWorld()
  if self.modeIs(3):
    MinecraftScreenController(self).exportWorld(self.levelSummary.id, self.levelSummary.name, true)
  0

proc deleteWorld(self: WorldSettingsScreenController): uint32 {.impl: "worldsettingsscreencontroller_deleteWorld".} =
  if self.modeIs(2):
    self.model.deleteLevel(self.levelSummary.id)
  elif self.modeIs(3):
    var data = ModalScreenData()
    data.messageParams = @[self.levelSummary.name]
    data.message = "createWorldScreen.deleteWarningFormat"
    data.title = "createWorldScreen.delete.confirm"
    data.firstButton = "createWorldScreen.delete"
    data.secondButton = "gui.cancel"
    let levelId = self.levelSummary.id

    let w = weak(self.model)
    self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} =
      let model = w.lock()
      if model != nil and accepted:
        model.deleteLevel(levelId)
        model.leaveScreen())
  0

proc chooseUGCLevelSeed(self: WorldSettingsScreenController): uint32 {.impl: "worldsettingsscreencontroller_chooseUGCLevelSeed".} =
  let self {.cursor.} = self
  if self.modeIs(1):
    self.model.navigateToUGCViewerScreen(proc (name: string, seed: string, texture: string) {.closure, raises: [].} =
      if not self.modeIs(0):
        self.levelData.setLevelName(name)
      self.unk200 = seed
      self.unk204 = texture)
  0
