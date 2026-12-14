import api
import game/components/componentstypes
import ui/controllers/containerevents
import ui/controllers/contentaccess

proc nameMap(entries: openArray[(string, int32)]): HashMap[string, int32] {.raises: [].} =
  result = initHashMap[string, int32](entries.len)
  for entry in entries:
    result[entry[0]] = entry[1]

proc renderDistanceLabel(value: int32): string {.raises: [].} =
  I18n.get("options.renderDistanceFormat", @[$value])

proc construct(self: GeneralSettingsScreenController, model: MinecraftScreenModel) {.impl: "generalsettingsscreencontroller_construct".} =
  construct(SettingsScreenControllerBase(self), model)
  self.languages = @[]
  self.unk208 = 0
  self.contentManager = nil
  self.globalSource = nil
  self.registerControllerCallbacks()
  self.registerEventHandlers()
  self.setExitBehavior(ScreenExitBehavior(3))
  self.initLanguageList()
  self.contentManager = self.model.createContentManager()
  let source = self.contentManager[].loadContent(ContentType(3), ContentFlags(0x10))
  if source.sourceType == 1:
    self.globalSource = source
  var filter = initInvalidPacksFilterGroup()
  discard filter.addFilter(PackType(0)).addFilter(PackType(2)).addFilter(PackType(1)).addFilter(PackType(3))
  discard self.contentManager[].loadContent(filter)
  self.registerSubController(newResourcePacksScreenController(self.model, SettingsScreenMode(0), self.contentManager[], ContentType(3), filter, "_global"))
  self.registerSubController(newStorageManagementScreenController(self.model, self.contentManager[]))

proc registerControllerCallbacks(self: GeneralSettingsScreenController) {.impl: "generalsettingsscreencontroller_registerControllerCallbacks".} =
  let self {.cursor.} = self
  discard self.model.getOptions()
  let playerName = Options.mOptions[OptionID(0)]
  self.setupCallbacksForStringOption("player_name_text_box", "#player_name", "#player_name_enabled",
    proc (): bool {.closure, raises: [].} = playerName.canModify(),
    proc (): string {.closure, raises: [].} = playerName.getString(),
    proc (value: string) {.closure, raises: [].} = StringOption(playerName).set(value),
    proc (value: string): bool {.closure, raises: [].} = true,
    proc (value: string): bool {.closure, raises: [].} =
      if playerName.canModify():
        if value.len != 0:
          return true
        StringOption(playerName).set(I18n.get("options.defaultName"))
        return false
      true)
  self.bindBool(initStringHash("#logged_in"), proc (): bool {.closure, raises: [].} = self.model.isSignedIn(), always)
  self.bindBool(initStringHash("#not_logged_in"), proc (): bool {.closure, raises: [].} = not self.model.isSignedIn(), always)
  self.bindString(initStringHash("#gamertag_label"), proc (): string {.closure, raises: [].} =
    I18n.get("options.gamertag", @[self.model.getCurrentGamertag()]), always)
  self.registerButtonClickHandler(int16(self.getNameId("sign_in_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if not self.model.getOptions().getHasEverLoggedIntoXbl():
      self.model.navigateToXblFirstLaunchScreen()
      return UiViewRequest(8)
    self.attemptSignIn(nil)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("change_gamertag_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =

    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("manage_account_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =

    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("sign_out_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    var data = ModalScreenData()
    data.title = "xbl.signOut.title"
    data.message = I18n.get("xbl.signOut.message1")
    data.message.add "\n\n"
    data.message.add I18n.get("xbl.signOut.message2")
    data.firstButton = "xbox.signout"
    data.secondButton = "options.goBack"
    data.buttonMode = ModalScreenButtonMode(0)
    let w = weak(self)
    self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} =
      let controller = w.lock()
      if controller != nil and accepted:
        controller.model.signOut())
    UiViewRequest(1))
  self.setUpCallbacksForDropdownOption(OptionID(16), "file_storage_location",
    nameMap([("#storage_location_radio_external", 1'i32), ("#storage_location_radio_package", 2'i32)]),
    GeneralSettingsScreenController.fileStorageLocationLabels)
  self.registerButtonClickHandler(int16(self.getNameId("create_world_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.setResourcePackStack()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.setResourcePackStack()
    UiViewRequest(0))
  self.setUpCallbacksForBooleanOption(OptionID(132), "allow_cellular_data", true)
  self.setUpCallbacksForBooleanOption(OptionID(134), "enable_chat_text_to_speech", true)
  self.setUpCallbacksForBooleanOption(OptionID(133), "websocket_encryption", false)
  self.setUpCallbacksForBooleanOption(OptionID(38), "full_screen", true)
  self.setUpCallbacksForBooleanOption(OptionID(39), "advanced_video_options", true)
  self.setUpCallbacksForDropdownOption(OptionID(43), "ui_profile_dropdown",
    nameMap([("#ui_profile_radio_classic", 0'i32), ("#ui_profile_radio_pocket", 1'i32)]),
    GeneralSettingsScreenController.uiProfileLabels)
  self.setUpCallbacksForStepOption(OptionID(41), "gui_scale", proc (value: int32): string {.closure, raises: [].} =
    I18n.get(if value < -1: "options.guiScale.minimum" elif value < 0: "options.guiScale.medium" else: "options.guiScale.maximum"), false, false)
  self.registerButtonClickHandler(int16(self.getNameId("setup_safe_zone_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.navigateToSafeZoneScreen()
    UiViewRequest(0))
  discard self.model.getPrimaryUserOptions()
  let fov = Options.mOptions[OptionID(33)]
  self.setUpCallbacksForFloatOption("field_of_view", "#field_of_view", "#field_of_view_enabled", "#field_of_view_slider_label",
    proc (): string {.closure, raises: [].} =
      I18n.get(if self.model.isHolographic(): "options.livingRoomFOV" else: fov.getCaptionId()),
    proc (): bool {.closure, raises: [].} =
      if self.model.getOptions().getPrimaryUserStatus(): fov.canModify() else: false,
    proc (): float32 {.closure, raises: [].} = fov.getFloat(),
    proc (value: float32) {.closure, raises: [].} = FloatOption(fov).set(value),
    proc (): float32 {.closure, raises: [].} = fov.getFloatMin(),
    proc (): float32 {.closure, raises: [].} = fov.getFloatMax(),
    "options.fov.format", SettingsScreenControllerBase.defaultProgressSliderOptionLabeller)
  self.setUpCallbacksForStepOption(OptionID(20), "render_distance", proc (value: int32): string {.closure, raises: [].} = renderDistanceLabel(value), true, true)
  self.setUpCallbacksForStepOption(OptionID(54), "vr_render_distance", proc (value: int32): string {.closure, raises: [].} = renderDistanceLabel(value), true, true)
  self.setUpCallbacksForStepOption(OptionID.maxFramerate, "max_framerate", proc (value: int32): string {.closure, raises: [].} =
    case value
    of 0: "V-Sync"
    of -1: "∞"
    else: $value, true, true)
  self.setUpCallbacksForDropdownOption(OptionID(121), "dev_debug_hud_dropdown",
    nameMap([("#debug_hud_radio_off", 0'i32), ("#debug_hud_radio_basic", 1'i32), ("#debug_hud_radio_workerthreads", 2'i32),
      ("#debug_hud_radio_renderchunks", 3'i32), ("#debug_hud_radio_debugtextures", 4'i32)]),
    GeneralSettingsScreenController.debugHudLabels)
  self.setUpCallbacksForFloatOption(OptionID(36), "gamma", SettingsScreenControllerBase.defaultOptionFormat, SettingsScreenControllerBase.defaultProgressSliderOptionLabeller, true)
  self.setUpCallbacksForFloatOption(OptionID(47), "vr_gamma", SettingsScreenControllerBase.defaultOptionFormat, SettingsScreenControllerBase.defaultProgressSliderOptionLabeller, true)
  self.setUpCallbacksForStepOption(OptionID(34), "msaa", proc (value: int32): string {.closure, raises: [].} = $value, false, true)
  self.bindBool(initStringHash("#show_msaa"), proc (): bool {.closure, raises: [].} = self.model.supportsMSAA(), always)
  self.setUpCallbacksForStepOption(OptionID(86), "vr_msaa", proc (value: int32): string {.closure, raises: [].} = $value, false, true)
  self.bindBool(initStringHash("#show_vr_msaa"), proc (): bool {.closure, raises: [].} =
    if not self.model.isHolographic():
      return false
    discard self.model.getOptions()
    Options.mOptions[OptionID(86)].getValues().len > 1, always)
  self.setUpCallbacksForBooleanOption(OptionID(35), "texel_aa", true)
  let showTexelAA = not defined(android) and (desktopTexelAA or Gl.isOpenGLES3())
  self.bindBool(initStringHash("#show_texel_aa"), proc (): bool {.closure, raises: [].} = showTexelAA, always)
  self.setUpCallbacksForFloatOption(OptionID(21), "particle_render_distance", SettingsScreenControllerBase.defaultOptionFormat, SettingsScreenControllerBase.defaultProgressSliderOptionLabeller, true)
  self.setUpCallbacksForFloatOption(OptionID(49), "vr_particle_render_distance", SettingsScreenControllerBase.defaultOptionFormat, SettingsScreenControllerBase.defaultProgressSliderOptionLabeller, true)
  self.setUpCallbacksForDropdownOption(OptionID(2), "third_person_dropdown",
    nameMap([("#thirdperson_radio_first", 0'i32), ("#thirdperson_radio_third_back", 1'i32), ("#thirdperson_radio_third_front", 2'i32)]),
    GeneralSettingsScreenController.thirdPersonLabels)
  self.setUpCallbacksForBooleanOption(OptionID(22), "view_bobbing", false)
  self.setUpCallbacksForBooleanOption(OptionID(23), "graphics_toggle", false)
  self.setUpCallbacksForBooleanOption(OptionID(28), "fancy_skies", true)
  self.setUpCallbacksForBooleanOption(OptionID(24), "transparent_leaves", true)
  self.setUpCallbacksForBooleanOption(OptionID(25), "smooth_lighting", true)
  self.setUpCallbacksForBooleanOption(OptionID.debugMenu, "debug_menu", false)
  self.setUpCallbacksForBooleanOption(OptionID.showCoordinates, "show_coordinates", false)
  self.setUpCallbacksForBooleanOption(OptionID(30), "hide_gui", false)
  self.setUpCallbacksForBooleanOption(OptionID(51), "vr_hide_gui", false)
  self.setUpCallbacksForBooleanOption(OptionID(7), "limit_world_size", true)
  self.setUpCallbacksForBooleanOption(OptionID(58), "vr_3d_rendering", true)
  self.setUpCallbacksForBooleanOption(OptionID(80), "vr_mirror_texture", true)
  self.setUpCallbacksForBooleanOption(OptionID(77), "comfort_controls", true)
  self.setUpCallbacksForBooleanOption(OptionID(78), "show_comfort_select_screen", true)
  self.setUpCallbacksForBooleanOption(OptionID(67), "vr_living_room_cursor_centered", true)
  self.setUpCallbacksForBooleanOption(OptionID(50), "stutter_turn", true)
  self.setUpCallbacksForBooleanOption(OptionID(52), "stutter_turn_sound", true)
  self.setUpCallbacksForBooleanOption(OptionID(57), "stutter_constant_angle_or_time", true)
  self.setUpCallbacksForBooleanOption(OptionID(53), "vr_hmd_displacement", true)
  self.bindBool(initStringHash("#device_has_positional_tracking"), proc (): bool {.closure, raises: [].} = false, always)
  self.setUpCallbacksForBooleanOption(OptionID(56), "vr_head_steering", true)
  self.setUpCallbacksForBooleanOption(OptionID(75), "vr_roll_turn", true)
  self.setUpCallbacksForBooleanOption(OptionID(68), "vr_linear_jump", true)
  self.setUpCallbacksForBooleanOption(OptionID(69), "vr_linear_motion", false)
  self.setUpCallbacksForBooleanOption(OptionID(70), "sticky_mining", true)
  self.setUpCallbacksForBooleanOption(OptionID(71), "sticky_mining_hand", true)
  self.setUpCallbacksForBooleanOption(OptionID(66), "vr_hud_drifts", true)
  self.setUpCallbacksForBooleanOption(OptionID(81), "vr_hand_controls_item", true)
  self.setUpCallbacksForBooleanOption(OptionID(82), "vr_hand_controls_hud", true)
  self.setUpCallbacksForBooleanOption(OptionID(83), "vr_hand_pointer", true)
  self.setUpCallbacksForBooleanOption(OptionID(84), "vr_hands_visible", true)
  self.setUpCallbacksForFloatOption(OptionID(45), "music_volume", SettingsScreenControllerBase.defaultOptionFormat, SettingsScreenControllerBase.defaultProgressSliderOptionLabeller, true)
  self.setUpCallbacksForFloatOption(OptionID(44), "sound_volume", SettingsScreenControllerBase.defaultOptionFormat, SettingsScreenControllerBase.defaultProgressSliderOptionLabeller, true)
  self.registerToggleChangeEventHandler(int16(self.getNameId("languages")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    discard self.handleLanguageChoiceClick(data.index)
    UiViewRequest(1))
  self.bindGridSize(initStringHash("#language_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    (1'i32, int32(self.languages.len)), always)
  self.bindStringForCollection(initStringHash("languages"), initStringHash("#language_description"), proc (index: int32): string {.closure, raises: [].} =
    self.languages[index][1], alwaysAt)
  self.bindBoolForCollection(initStringHash("languages"), initStringHash("#language_initial_selected"), proc (index: int32): bool {.closure, raises: [].} =
    self.unk208 == index, alwaysAt)
  self.bindIntForCollection(initStringHash("languages"), initStringHash("#default_focus_precedence"), proc (index: int32): int32 {.closure, raises: [].} =
    int32(self.unk208 == index), alwaysAt)

proc registerEventHandlers(self: GeneralSettingsScreenController) {.impl: "generalsettingsscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.attribution_popup")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    var data = ModalScreenData()
    data.title = "options.attribution"
    data.message = "attribution.viewAttribution"
    data.firstButton = "attribution.goBack"
    data.buttonMode = ModalScreenButtonMode(1)
    self.displayCustomModalPopup(data, nil)
    UiViewRequest(1))

proc initLanguageList(self: GeneralSettingsScreenController) {.impl: "generalsettingsscreencontroller_initLanguageList".} =
  let current = I18n.getCurrentLanguage().getFullLanguageCode()
  self.languages.setLen(0)
  for code in I18n.getSupportedLanguageCodes():
    self.languages.add((code, I18n.getLanguageName(code)))
  stdSort(self.languages, proc (a, b: (string, string)): bool = a[1] < b[1])
  for i in 0 ..< self.languages.len:
    if self.languages[i][0] == current:
      self.unk208 = int32(i)
      break

proc destruct(self: GeneralSettingsScreenController) {.impl: "generalsettingsscreencontroller_destruct".} =
  self.contentManager = nil
  self.languages.setLen(0)
  SettingsScreenControllerBase_destruct(self)

proc addStaticScreenVars(self: GeneralSettingsScreenController, vars: var JsonValue) {.impl: "generalsettingsscreencontroller_addStaticScreenVars".} =
  vars.mget("$is_pregame") = toJson(self.model.isPreGame())
  ScreenController_addStaticScreenVars(self, vars)

proc setResourcePackStack(self: GeneralSettingsScreenController) {.impl: "generalsettingsscreencontroller_setResourcePackStack".} =
  if not self.model.isPreGame() or self.globalSource == nil:
    return
  self.globalSource.save()
  var identities: seq[PackIdVersion]
  for item in self.globalSource.items:
    if asPack(item).state == 1:
      identities.add asPack(item).manifest.getIdentity()
  let current = self.model.getResourcePackManager().getStack(ResourcePackStackType(3)).getStackAsIdentities()
  var same = identities.len == current.len
  if same:
    for i in 0 ..< identities.len:
      if not (identities[i] == current[i]):
        same = false
        break
  if not same:
    let stack = newResourcePackStack(identities, self.model.getResourcePackRepository())
    self.model.getResourcePackManager().setStack(stack, ResourcePackStackType(3), true)

proc handleLanguageChoiceClick(self: GeneralSettingsScreenController, index: int32): uint32 {.impl: "generalsettingsscreencontroller_handleLanguageChoiceClick".} =
  if index >= 0 and self.unk208 != index:
    I18n.chooseLanguage(self.languages[index][0])
    self.model.setLanguage()
    self.unk208 = index
  1
