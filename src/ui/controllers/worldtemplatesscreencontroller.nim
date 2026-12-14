import api
import game/components/componentstypes
import ui/controllers/containerevents

proc samePacks(a, b: seq[ResourceLocation]): bool {.raises: [].} =
  if a.len != b.len:
    return false
  for i in 0 ..< a.len:
    if a[i].path != b[i].path or int32(a[i].fileSystem) != int32(b[i].fileSystem):
      return false
  true

proc construct(self: WorldTemplatesScreenController, model: PlayScreenModel, a1: bool) {.impl: "worldtemplatesscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.playScreenModel = model
  self.unk1b0 = ""
  self.filterGroup = initInvalidPacksFilterGroup()
  self.invalidPacks = @[]
  self.loadingPacks = @[]
  self.nextInvalidCheck = 0
  self.nextLoadingCheck = 0
  self.currentTab = 0
  self.unk1ec = true
  if not a1:
    if self.playScreenModel.isXBLEnabled() and not self.playScreenModel.isRealmsDisabledForBeta():
      self.unk1ec = self.playScreenModel.isEduMode()
  self.playScreenModel.repopulateWorldTemplates()
  self.registerBindings()
  self.registerEventHandlers()
  discard self.filterGroup.addFilter(PackType(3))
  self.invalidPacks = self.playScreenModel.getResourcePackRepository().getInvalidPacks(self.filterGroup)
  self.loadingPacks = self.playScreenModel.getLoadingPacks(PackType(3))

proc registerBindings(self: WorldTemplatesScreenController) {.impl: "worldtemplatesscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindStringForCollection(initStringHash("world_templates"), initStringHash("#world_template_name"), proc (index: int32): string {.closure, raises: [].} =
    I18n.get(self.playScreenModel.getWorldTemplateAtIndex(index).getWorldName()), alwaysAt)
  self.bindStringForCollection(initStringHash("world_templates"), initStringHash("#world_template_description"), proc (index: int32): string {.closure, raises: [].} =
    I18n.get("selectTemplate.templateDescription"), alwaysAt)
  self.bindStringForCollection(initStringHash("world_templates"), initStringHash("#world_template_version"), proc (index: int32): string {.closure, raises: [].} =
    self.playScreenModel.getWorldTemplateAtIndex(index).getVersion(), alwaysAt)
  self.bindStringForCollection(initStringHash("world_templates"), initStringHash("#screenshot_texture"), proc (index: int32): string {.closure, raises: [].} =
    self.getScreenshotTexture(self.playScreenModel.getWorldTemplateAtIndex(index)), alwaysAt)
  self.bindStringForCollection(initStringHash("world_templates"), initStringHash("#screenshot_file_system"), proc (index: int32): string {.closure, raises: [].} =
    ResourceUtil.stringFromPath(ResourceFileSystem(self.getFileSystem(self.playScreenModel.getWorldTemplateAtIndex(index)))), alwaysAt)
  self.bindStringForCollection(initStringHash("world_templates"), initStringHash("#screenshot_zip_folder"), proc (index: int32): string {.closure, raises: [].} =
    self.getZipFolder(self.playScreenModel.getWorldTemplateAtIndex(index)), alwaysAt)
  self.bindBoolForCollection(initStringHash("world_templates"), initStringHash("#is_premium_locked"), proc (index: int32): bool {.closure, raises: [].} =
    self.showLockedIcon(self.playScreenModel.getWorldTemplateAtIndex(index)), alwaysAt)
  self.bindBoolForCollection(initStringHash("world_templates"), initStringHash("#is_premium_unlocked"), proc (index: int32): bool {.closure, raises: [].} =
    let info = self.playScreenModel.getWorldTemplateAtIndex(index)
    if info == nil: true else: not info.isPremiumLocked(), alwaysAt)
  self.bindGridSize(initStringHash("#world_template_item_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    let count = self.playScreenModel.getWorldCount(WorldType(5), NetworkWorldType(0))
    if count > 0: (1'i32, count) else: (0'i32, 0'i32), always)
  self.bindStringForCollection(initStringHash("invalid_world_templates"), initStringHash("#world_template_name"), proc (index: int32): string {.closure, raises: [].} =
    Util.getFileName(self.getInvalidResource(index).path), alwaysAt)
  self.bindStringForCollection(initStringHash("invalid_world_templates"), initStringHash("#world_template_description"), proc (index: int32): string {.closure, raises: [].} =
    I18n.get("resourcePack.invalid.description"), alwaysAt)
  self.bindStringForCollection(initStringHash("invalid_world_templates"), initStringHash("#world_template_version"), proc (index: int32): string {.closure, raises: [].} =
    "", alwaysAt)
  self.bindStringForCollection(initStringHash("invalid_world_templates"), initStringHash("#screenshot_texture"), proc (index: int32): string {.closure, raises: [].} =
    WorldTemplatesScreenController.INVALID_WORLD_SCREENSHOT, alwaysAt)
  self.bindStringForCollection(initStringHash("invalid_world_templates"), initStringHash("#screenshot_file_system"), proc (index: int32): string {.closure, raises: [].} =
    ResourceUtil.stringFromPath(ResourcePack.getDefaultItemFileSystem()), alwaysAt)
  self.bindBoolForCollection(initStringHash("invalid_world_templates"), initStringHash("#is_premium_locked"), proc (index: int32): bool {.closure, raises: [].} =
    false, alwaysAt)
  self.bindBoolForCollection(initStringHash("invalid_world_templates"), initStringHash("#is_premium_unlocked"), proc (index: int32): bool {.closure, raises: [].} =
    false, alwaysAt)
  self.bindGridSize(initStringHash("#invalid_world_template_item_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    if self.invalidPacks.len > 0: (1'i32, int32(self.invalidPacks.len)) else: (0'i32, 0'i32), always)
  self.bindStringForCollection(initStringHash("loading_world_templates"), initStringHash("#world_template_name"), proc (index: int32): string {.closure, raises: [].} =
    Util.getFileName(self.getLoadingResource(index).path), alwaysAt)
  self.bindStringForCollection(initStringHash("loading_world_templates"), initStringHash("#world_template_description"), proc (index: int32): string {.closure, raises: [].} =
    I18n.get("resourcePack.loading.description"), alwaysAt)
  self.bindStringForCollection(initStringHash("loading_world_templates"), initStringHash("#world_template_version"), proc (index: int32): string {.closure, raises: [].} =
    "", alwaysAt)
  self.bindStringForCollection(initStringHash("loading_world_templates"), initStringHash("#screenshot_texture"), proc (index: int32): string {.closure, raises: [].} =
    WorldTemplatesScreenController.LOADING_WORLD_SCREENSHOT, alwaysAt)
  self.bindStringForCollection(initStringHash("loading_world_templates"), initStringHash("#screenshot_file_system"), proc (index: int32): string {.closure, raises: [].} =
    ResourceUtil.stringFromPath(ResourcePack.getDefaultItemFileSystem()), alwaysAt)
  self.bindBoolForCollection(initStringHash("loading_world_templates"), initStringHash("#is_premium_locked"), proc (index: int32): bool {.closure, raises: [].} =
    false, alwaysAt)
  self.bindBoolForCollection(initStringHash("loading_world_templates"), initStringHash("#is_premium_unlocked"), proc (index: int32): bool {.closure, raises: [].} =
    false, alwaysAt)
  self.bindGridSize(initStringHash("#loading_world_template_item_grid_dimension"), proc (): (int32, int32) {.closure, raises: [].} =
    if self.loadingPacks.len > 0: (1'i32, int32(self.loadingPacks.len)) else: (0'i32, 0'i32), always)
  self.bindString(initStringHash("#generate_random_button_text"), proc (): string {.closure, raises: [].} =
    if not self.playScreenModel.isSignedIn() and self.currentTab != 0:
      if self.playScreenModel.isXBLEnabled(): "selectTemplate.signIn" else: "selectTemplate.unableToSignIn"
    else:
      "selectTemplate.generateRandom", always)
  self.bindBool(initStringHash("#templates_visible"), proc (): bool {.closure, raises: [].} = self.currentTab == 0, always)
  self.bindBool(initStringHash("#realms_info_visible"), proc (): bool {.closure, raises: [].} = self.currentTab == 1, always)
  self.bindBool(initStringHash("#templates_padding_visible"), proc (): bool {.closure, raises: [].} =
    if self.currentTab != 0:
      return false
    let count = self.playScreenModel.getWorldCount(WorldType(5), NetworkWorldType(0))
    int32(self.invalidPacks.len) + count != -int32(self.loadingPacks.len), always)

proc registerEventHandlers(self: WorldTemplatesScreenController) {.impl: "worldtemplatesscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_world_template_clicked")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.playScreenModel.handleWorldTemplateClicked(self.getCollectionIndex(bag))
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.generate_random")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.unk1ec:
      self.playScreenModel.navigateToCreateNewWorldFromScratchScreen()
      return UiViewRequest(8)
    if self.currentTab == 0:
      self.playScreenModel.navigateToCreateNewWorldFromScratchScreen()
      return UiViewRequest(0)
    if self.playScreenModel.isSignedIn():
      return UiViewRequest(0)
    if self.playScreenModel.getOptions().getHasEverLoggedIntoXbl():
      self.attemptSignIn(nil)
      return UiViewRequest(1)
    self.playScreenModel.navigateToXblFirstLaunchScreen()
    UiViewRequest(8))
  self.registerButtonClickHandler(int16(self.getNameId("button.help")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.playScreenModel.navigateToCreateWorldUpsellScreen(false, "help")
    UiViewRequest(0))
  self.registerToggleChangeEventHandler(int16(self.getNameId("world_toggle")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    let index = data.index
    if cast[uint32](index) <= 1'u32:
      self.currentTab = index
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.menu_invalid_world_template_clicked")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.handleInvalidPackClicked(bag)
    UiViewRequest(1))

proc addStaticScreenVars(self: WorldTemplatesScreenController, vars: var JsonValue) {.impl: "worldtemplatesscreencontroller_addStaticScreenVars".} =
  vars.mget("$default_tab") = toJson(self.currentTab)
  vars.mget("$hide_top_bar") = toJson(if self.unk1ec: true else: self.playScreenModel.isEduMode())

proc tick(self: WorldTemplatesScreenController): uint32 {.impl: "worldtemplatesscreencontroller_tick".} =
  result = MinecraftScreenController_tick(self)
  let now = steadyClockNowNs()
  if self.nextInvalidCheck < now or self.playScreenModel.foundNewWorldTemplates():
    self.playScreenModel.repopulateWorldTemplates()
    let packs = self.playScreenModel.getResourcePackRepository().getInvalidPacks(self.filterGroup)
    if not samePacks(self.invalidPacks, packs):
      self.invalidPacks = packs
    self.nextInvalidCheck = now +% 5_000_000_000'i64
    result = result or 1
  if self.nextLoadingCheck < now:
    let packs = self.playScreenModel.getLoadingPacks(PackType(3))
    if not samePacks(self.loadingPacks, packs):
      self.loadingPacks = packs
      self.playScreenModel.repopulateWorldTemplates()
      self.invalidPacks = self.playScreenModel.getResourcePackRepository().getInvalidPacks(self.filterGroup)
      result = result or 1
    self.nextLoadingCheck = now +% 1_000_000_000'i64

proc getInvalidResource(self: WorldTemplatesScreenController, index: int32): ResourceLocation {.impl: "worldtemplatesscreencontroller_getInvalidResource".} =
  if index < 0 or index >= int32(self.invalidPacks.len):
    return ResourceLocation(path: "", fileSystem: ResourceFileSystem(0), unk8: "")
  self.invalidPacks[index]

proc getLoadingResource(self: WorldTemplatesScreenController, index: int32): ResourceLocation {.impl: "worldtemplatesscreencontroller_getLoadingResource".} =
  if index < 0 or index >= int32(self.loadingPacks.len):
    return ResourceLocation(path: "", fileSystem: ResourceFileSystem(0), unk8: "")
  self.loadingPacks[index]

proc getScreenshotTexture(self: WorldTemplatesScreenController, info: WorldTemplateInfo): string {.impl: "worldtemplatesscreencontroller_getScreenshotTexture".} =
  let path = info.getWorldIconPath()
  if path.len == 0: WorldTemplatesScreenController.DEFAULT_WORLD_SCREENSHOT else: path

proc getFileSystem(self: WorldTemplatesScreenController, info: WorldTemplateInfo): int32 {.impl: "worldtemplatesscreencontroller_getFileSystem".} =
  if info.getWorldIconPath().len != 0: 2 else: 0

proc getZipFolder(self: WorldTemplatesScreenController, info: WorldTemplateInfo): string {.impl: "worldtemplatesscreencontroller_getZipFolder".} =
  if int32(info.getPackManifest().getManifestOrigin()) == 1 and info.getWorldIconPath().len != 0:
    return info.getWorldPath()
  ""

proc showLockedIcon(self: WorldTemplatesScreenController, info: WorldTemplateInfo): bool {.impl: "worldtemplatesscreencontroller_showLockedIcon".} =
  if info == nil: false else: info.isPremiumLocked()

proc handleInvalidPackClicked(self: WorldTemplatesScreenController, bag: UIPropertyBag): uint32 {.impl: "worldtemplatesscreencontroller_handleInvalidPackClicked".} =
  let index = self.getCollectionIndex(bag)
  self.playScreenModel.navigateToManifestValidationScreen(self.getInvalidResource(index), nil)
  1

proc getCollectionIndex(self: WorldTemplatesScreenController, bag: UIPropertyBag): int32 {.impl: "worldtemplatesscreencontroller_getCollectionIndex".} =
  bagInt(bag, "#collection_index", -1)

proc destruct(self: WorldTemplatesScreenController) {.impl: "worldtemplatesscreencontroller_destruct".} =
  self.loadingPacks.setLen(0)
  self.invalidPacks.setLen(0)
  MinecraftScreenController_destruct(self)
