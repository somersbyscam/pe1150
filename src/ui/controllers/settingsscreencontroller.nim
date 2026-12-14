import api
import ui/components/controlhelpers
import ui/controllers/containerevents
import game/components/componentstypes

proc construct(self: SettingsScreenController, model: MinecraftScreenModel, world: RealmsWorld, initialTab: SettingsTabIndex) {.impl: "settingsscreencontroller_construct".} =
  construct(SettingsScreenControllerBase(self), model)
  self.unk200 = false
  self.initialTab = initialTab
  self.unk208 = ""
  self.mode = SettingsScreenMode(4)
  self.unk210 = true
  self.realmsWorld = world
  self.unk264 = nil
  self.unk274 = nil
  self.unk258 = 0
  self.unk25c = 0
  self.unk260 = false
  self.unk261 = false
  self.levelSummary = initLevelSummary()
  self.tabNames = initHashMap[int32, string](10)
  self.init()

proc init(self: SettingsScreenController) {.impl: "settingsscreencontroller_init".} =
  self.makeSureInitialTabIsValid()
  self.registerEventHandlers()
  self.registerBindings()
  self.registerSubControllers()
  var exitToStart = true
  if not self.unk210 and int32(self.mode) != 3:
    if int32(self.mode) == 0:
      exitToStart = if not self.model.isPreGame(): false else: self.unk261
    else:
      exitToStart = false
  self.setExitBehavior(ScreenExitBehavior(if exitToStart: 3 else: 0))
  self.tabNames.emplace(0, "")
  self.tabNames.emplace(1, " - game_tab")
  self.tabNames.emplace(3, " - level_texture_pack_tab")
  self.tabNames.emplace(4, " - addon_tab")
  self.tabNames.emplace(2, " - multiplayer_tab")
  self.tabNames.emplace(5, " - realm_tab")
  self.tabNames.emplace(6, " - members_tab")
  self.tabNames.emplace(7, " - subscription_tab")
  self.tabNames.emplace(8, " - dev_options_tab")
  self.tabNames.emplace(9, " - keyboard_and_mouse_tab")
  self.tabNames.emplace(10, " - controller_tab")
  self.tabNames.emplace(11, " - touch_tab")
  self.tabNames.emplace(12, " - profile_tab")
  self.tabNames.emplace(13, " - global_texture_pack_tab")
  self.tabNames.emplace(14, " - storage_tab")
  self.tabNames.emplace(15, " - video_tab")
  self.tabNames.emplace(16, " - vr_tab")
  self.tabNames.emplace(17, " - sound_tab")
  self.tabNames.emplace(18, " - language_tab")
  self.tabNames.emplace(19, " - debug_tab")

proc construct(self: SettingsScreenController, model: MinecraftScreenModel, levelSummary: LevelSummary, initialTab: SettingsTabIndex, a3: bool) {.impl: "settingsscreencontroller_constructV2".} =
  construct(SettingsScreenControllerBase(self), model)
  self.unk200 = false
  self.initialTab = initialTab
  self.unk208 = ""
  self.mode = SettingsScreenMode(0)
  self.unk210 = if self.model.isRealmLevel(): self.model.isRealmOwner() else: false
  self.realmsWorld = RealmsWorld()
  self.unk258 = 0
  self.unk25c = 0
  self.unk260 = false
  self.unk261 = a3
  self.unk264 = nil
  self.unk274 = nil
  self.levelSummary = levelSummary
  self.tabNames = initHashMap[int32, string](10)
  self.init()

proc construct(self: SettingsScreenController, model: MinecraftScreenModel, a1: bool, initialTab: SettingsTabIndex) {.impl: "settingsscreencontroller_constructV3".} =
  construct(SettingsScreenControllerBase(self), model)
  self.unk200 = false
  self.initialTab = initialTab
  self.unk208 = ""
  self.mode = SettingsScreenMode(if a1: int32(model.isPreGame()) else: 0'i32)
  self.unk210 = if self.model.isRealmLevel(): self.model.isRealmOwner() else: false
  self.realmsWorld = RealmsWorld()
  self.unk264 = nil
  self.unk274 = nil
  self.unk258 = 0
  self.unk25c = 0
  self.unk260 = false
  self.unk261 = false
  self.levelSummary = initLevelSummary()
  self.tabNames = initHashMap[int32, string](10)
  self.init()

proc construct(self: SettingsScreenController, model: MinecraftScreenModel, levelSummary: LevelSummary, a2: bool, initialTab: SettingsTabIndex) {.impl: "settingsscreencontroller_constructV4".} =
  construct(SettingsScreenControllerBase(self), model)
  self.unk200 = false
  self.initialTab = initialTab
  self.unk208 = ""
  if a2 and model.isPreGame():
    self.mode = SettingsScreenMode(2)
  else:
    self.mode = SettingsScreenMode(int32(model.isPreGame()) * 3)
  self.unk210 = if self.model.isRealmLevel(): self.model.isRealmOwner() else: false
  self.realmsWorld = RealmsWorld()
  self.unk258 = 0
  self.unk25c = 0
  self.unk260 = false
  self.unk261 = true
  self.unk264 = nil
  self.unk274 = nil
  self.levelSummary = levelSummary
  self.tabNames = initHashMap[int32, string](10)
  self.init()

proc destruct(self: SettingsScreenController) {.impl: "settingsscreencontroller_destruct".} =
  self.tabNames.clear()
  self.unk274 = nil
  self.unk264 = nil
  SettingsScreenControllerBase_destruct(self)

proc onOpen(self: SettingsScreenController) {.impl: "settingsscreencontroller_onOpen".} =
  if not self.unk200 and self.unk264 != nil:
    var request = ScreenViewTabSwitch(index: int32(self.initialTab))
    self.unk264(request)
    self.unk200 = request.found
  ScreenController_onOpen(self)

proc makeSureInitialTabIsValid(self: SettingsScreenController) {.impl: "settingsscreencontroller_makeSureInitialTabIsValid".} =
  var tab = int32(self.initialTab)
  if cast[uint32](tab -% 1) >= 0x13'u32:
    if int32(self.mode) == 0 and self.model.isPreGame():
      if self.model.isGearVR() or self.model.isInputModeGamepad():
        tab = 10
      elif self.model.isInputModeTouch():
        tab = 11
      else:
        tab = 9
    else:

      tab = if self.unk210: 5 else: 1
    self.initialTab = SettingsTabIndex(tab)
  self.currentTab = tab

proc registerEventHandlers(self: SettingsScreenController) {.impl: "settingsscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerToggleChangeEventHandler(int16(self.getNameId("navigation_tab")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    if not data.state:
      return UiViewRequest(0)
    let newTab = data.index
    let oldTab = self.currentTab
    self.currentTab = newTab
    let bag = toggleBag(data)
    self.unk208 = if bag != nil: bagString(bag, "#panel_title", "") else: ""
    if toggleFlag9(data):
      self.unk260 = true
    if oldTab != newTab:
      self.model.fireEventScreenChanged("")
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("create_world_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.handleMenuExitButton()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.back_to_selector_area")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.getInputMode() == 3 and self.getHoloUIInputMode() != 2:
      self.unk260 = false
      if self.unk264 != nil:
        var request = ScreenViewTabSwitch(index: int32(self.currentTab))
        self.unk264(request)
      return UiViewRequest(1)
    UiViewRequest(0))
  self.registerInputModechangedEventHandler(proc (data: var InputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].} =
    self.reevaluateUsingGamepadModalBehavior(InputMode(data.mode), HoloUIInputMode(self.unk25c))
    UiViewRequest(0))
  self.registerHoloInputModeChangedEventHandler(proc (data: var HoloInputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].} =
    self.reevaluateUsingGamepadModalBehavior(InputMode(self.unk258), HoloUIInputMode(data.mode))
    UiViewRequest(0))

proc registerBindings(self: SettingsScreenController) {.impl: "settingsscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(initStringHash("#section_title"), proc (): string {.closure, raises: [].} = self.unk208, always)
  if int32(self.mode) != 3:
    self.bindString(initStringHash("#dialog_title"), proc (): string {.closure, raises: [].} =
      case int32(self.mode)
      of 4: ""
      of 2: "selectWorld.createTemplate"
      of 1: "selectWorld.create"
      else: "menu.settings", always)
  self.bindForGlobal(initStringHash("#navigation_tab_focus_precedence"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let index = bagInt(bag, "#toggle_group_forced_index", -1)
    setBagInt(bag, name, if index != self.currentTab: 1'i32 else: 2'i32))
  self.bindBool(initStringHash("#navigation_tab_toggle_on_hover"), proc (): bool {.closure, raises: [].} =
    self.getInputMode() == 3 and self.getHoloUIInputMode() != 2, always)
  self.bindBool(initStringHash("#content_area_focused"), proc (): bool {.closure, raises: [].} = self.isContentAreaFocused(), always)
  self.bindBool(initStringHash("#selector_area_focused"), proc (): bool {.closure, raises: [].} = self.isSelectorAreaFocused(), always)

proc registerSubControllers(self: SettingsScreenController) {.impl: "settingsscreencontroller_registerSubControllers".} =
  self.registerSubController(newControlsSettingsScreenController(self.model))
  self.registerSubController(newGeneralSettingsScreenController(self.model))
  if self.unk210:
    discard
  let mode = int32(self.mode)
  if mode == 1:
    self.registerSubController(newWorldSettingsScreenController(self.model, true))
  elif mode == 2:
    self.registerSubController(newWorldSettingsScreenController(self.model, self.levelSummary, true))
  elif mode == 3:
    self.registerSubController(newWorldSettingsScreenController(self.model, self.levelSummary, false))
  elif not self.model.isPreGame() and not self.unk210:
    self.registerSubController(newWorldSettingsScreenController(self.model, self.levelSummary, int32(self.mode) == 1))

proc getAdditionalScreenInfo(self: SettingsScreenController): string {.impl: "settingsscreencontroller_getAdditionalScreenInfo".} =
  self.tabNames.getOrDefault(self.currentTab)

proc addStaticScreenVars(self: SettingsScreenController, vars: var JsonValue) {.impl: "settingsscreencontroller_addStaticScreenVars".} =
  vars["$is_pregame"] = toJson(self.model.isPreGame())
  vars["$is_world_create"] = toJson(int32(self.mode) == 1)
  vars["$is_world_edit"] = toJson(int32(self.mode) == 3)
  vars["$is_template_create"] = toJson(int32(self.mode) == 2)
  vars["$is_realms_edit"] = toJson(int32(self.mode) == 4)
  vars["$is_mp_host"] = toJson(self.model.isMultiPlayerHost())
  vars["$is_mp_client"] = toJson(self.model.isMultiPlayerClient())

  vars["$non_config_realms_env"] = toJson(true)
  let platform = AppPlatform.singleton()
  vars["$storage_location_switch_enabled"] = toJson(not platform.isFireTV() and platform.getBuildPlatform() != 4)
  ScreenController_addStaticScreenVars(self, vars)

proc setViewCommand(self: SettingsScreenController, command: var ScreenViewCommand) {.impl: "settingsscreencontroller_setViewCommand".} =
  ScreenController_setViewCommand(self, command)
  self.unk264 = command.switchTab
  self.unk274 = command.focusHasAncestor

proc handleMenuExitButton(self: SettingsScreenController) {.impl: "settingsscreencontroller_handleMenuExitButton".} =
  discard self.model.getOptions()
  Options.save()

  if int32(self.mode) == 0 and self.model.isPreGame() and self.unk261:
    self.model.navigateToStartScreen()

proc usingGamepadModalBehavior(self: SettingsScreenController): bool {.impl: "settingsscreencontroller_usingGamepadModalBehavior".} =
  self.getInputMode() == 3 and self.getHoloUIInputMode() != 2

proc usingGamepadModalBehavior(self: SettingsScreenController, inputMode: InputMode, holoInputMode: HoloUIInputMode): bool {.impl: "settingsscreencontroller_usingGamepadModalBehaviorV2".} =
  int32(holoInputMode) != 2 and int32(inputMode) == 3

proc reevaluateUsingGamepadModalBehavior(self: SettingsScreenController, inputMode: InputMode, holoInputMode: HoloUIInputMode) {.impl: "settingsscreencontroller_reevaluateUsingGamepadModalBehavior".} =
  if self.unk274 != nil and (self.unk258 != 3 or self.unk25c == 2) and int32(inputMode) == 3 and int32(holoInputMode) != 2:
    self.unk260 = self.unk274("content_area")
  self.unk258 = int32(inputMode)
  self.unk25c = int32(holoInputMode)

proc isContentAreaFocused(self: SettingsScreenController): bool {.impl: "settingsscreencontroller_isContentAreaFocused".} =
  if self.getInputMode() == 3 and self.getHoloUIInputMode() != 2:
    return self.unk260
  false

proc isSelectorAreaFocused(self: SettingsScreenController): bool {.impl: "settingsscreencontroller_isSelectorAreaFocused".} =
  if self.getInputMode() == 3 and self.getHoloUIInputMode() != 2:
    return not self.unk260
  false

proc getButtonBDescription(self: SettingsScreenController): string {.impl: "settingsscreencontroller_getButtonBDescription".} =
  if self.getInputMode() == 3 and self.getHoloUIInputMode() != 2 and self.unk260:
    return "controller.buttonTip.back"
  "controller.buttonTip.exit"
