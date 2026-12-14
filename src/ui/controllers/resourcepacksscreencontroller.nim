import api
import game/components/componentstypes
import ui/controllers/screenproperties
import ui/controllers/contentaccess

proc construct(self: ResourcePacksScreenController, model: MinecraftScreenModel, mode: SettingsScreenMode, contentManager: var ContentManager, contentType: ContentType, filterGroup: InvalidPacksFilterGroup, a5: string) {.impl: "resourcepacksscreencontroller_construct".} =
  let self {.cursor.} = self
  construct(SettingsScreenControllerBase(self), model)
  self.contentManager = addr contentManager
  self.unk20c = a5
  self.selectedId = 0
  new(self.alive)
  self.unk220 = 0
  self.unk224 = true
  self.filterGroup = initInvalidPacksFilterGroup()
  self.unk234 = @[]

  self.dlcPreCheckHandler = nil
  self.cycleSeconds = 2
  self.lastCycleTime = systemClockNowNs()
  self.unk254 = 0
  self.unk258 = true
  self.setExitBehavior(ScreenExitBehavior(3))
  let wanted = contentType
  self.selectedView = contentManager.getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    if int64(item.contentType) != int64(wanted):
      return false
    if (int64(item.flags) and 0x10) == 0:
      return false
    asPack(item).state == 1)
  self.selectedView.setSortFunc(proc (a: ptr ContentItem, b: ptr ContentItem): bool {.closure, raises: [].} =
    asPack(a).order < asPack(b).order)
  self.selectedView.onReload(proc () {.closure, raises: [].} =
    self.unk258 = true
    self.unk254 = 1)
  self.availableView = contentManager.getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    if int64(item.contentType) != int64(wanted):
      return false
    if (int64(item.flags) and 0x10) == 0:
      return false
    asPack(item).state == 2)
  self.availableView.setSortFunc(proc (a: ptr ContentItem, b: ptr ContentItem): bool {.closure, raises: [].} =
    let first = asPack(a)
    let second = asPack(b)
    if first.lastModified == second.lastModified:
      return first.order < second.order
    cmp(first.lastModified, second.lastModified) > 0)
  let filters = filterGroup.filters
  self.invalidView = contentManager.getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =

    if (int64(item.flags) and 2) == 0:
      return false
    let own = addr asInvalid(item).filterGroup.filters
    if own[].len != filters.len:
      return false
    for i in 0 ..< filters.len:
      if int8(own[][i]) != int8(filters[i]):
        return false
    true)
  self.registerEventHandlers()
  self.registerBindings()
  self.setExitBehavior(ScreenExitBehavior(3))
  self.nextCycleIconIndex()
  self.model.addDownloadCallback(self.alive, proc (state: DownloadState) {.closure, raises: [].} =
    if int32(state) == 4:
      self.contentManager[].reloadSources())

proc registerEventHandlers(self: ResourcePacksScreenController) {.impl: "resourcepacksscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.selected_pack" & self.unk20c)), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handleSelectedPackClicked(bag)))
  self.registerButtonClickHandler(int16(self.getNameId("button.deselected_pack" & self.unk20c)), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handleDeselectPack()))
  self.registerButtonClickHandler(int16(self.getNameId("button.available_pack" & self.unk20c)), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handleAvailablePackClicked(bag)))
  self.registerButtonClickHandler(int16(self.getNameId("button.invalid_pack" & self.unk20c)), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.handleInvalidPackClicked(bag)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.move_left" & self.unk20c)), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    discard self.handleSelectedPackMoveClicked(bag)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.sort_up" & self.unk20c)), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handleSortPackClicked(bag, -1)))
  self.registerButtonClickHandler(int16(self.getNameId("button.sort_down" & self.unk20c)), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handleSortPackClicked(bag, 1)))
  self.registerButtonClickHandler(int16(self.getNameId("button.report_errors" & self.unk20c)), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.handleReportErrorsClicked(bag)))

proc registerBindings(self: ResourcePacksScreenController) {.impl: "resourcepacksscreencontroller_registerBindings".} =
  let suffix = self.unk20c
  let selected = "#selected_pack_items" & suffix
  let available = "#available_pack_items" & suffix
  self.bindGridSizeTo("#selected_grid_dimensions" & suffix, (1'i32, self.selectedView.getNumberOfItems()))
  self.bindGridSizeTo("#available_grid_dimensions" & suffix, (1'i32, self.availableView.getNumberOfItems()))
  self.bindStringTo("#default_item_texture" & suffix, ResourcePack.getDefaultItemIconPath())
  self.bindStringTo("#default_item_file_system" & suffix, ResourceUtil.stringFromPath(ResourcePack.getDefaultItemFileSystem()))
  self.bindStringTo("#total_size_binding" & suffix, Util.getFilesizeString(self.selectedView.getTotalSize()))
  self.bindStringTo("#cycling_icon_path" & suffix, self.getCyclingIconPath())
  self.bindStringTo("#cycling_icon_file_system" & suffix, self.getCyclingIconFileSystem())
  self.bindStringTo("#cycling_icon_zip" & suffix, self.getCyclingIconZip())
  self.bindStringForCollectionTo(selected, "#description", self.selectedView.getItem(cast[uint32](index)).description)
  self.bindStringForCollectionTo(available, "#description", self.availableView.getItem(cast[uint32](index)).description)
  self.bindStringForCollectionTo(selected, "#name", self.selectedView.getItem(cast[uint32](index)).name)
  self.bindStringForCollectionTo(available, "#name", self.availableView.getItem(cast[uint32](index)).name)
  self.bindStringForCollectionTo(selected, "#icon_path", asPack(self.selectedView.getItem(cast[uint32](index))).iconPath)
  self.bindStringForCollectionTo(available, "#icon_path", asPack(self.availableView.getItem(cast[uint32](index))).iconPath)
  self.bindStringForCollectionTo(selected, "#size"):
    let item = self.selectedView.getItem(cast[uint32](index))
    if item.size != 0: Util.getFilesizeString(item.size) else: Util.EMPTY_STRING
  self.bindStringForCollectionTo(available, "#size", self.getAvailableSize(index))
  self.bindBoolForCollectionTo(selected, "#can_move", self.selectedView.getItem(cast[uint32](index)).contentId == self.selectedId)
  self.bindBoolForCollectionTo(selected, "#can_sort_up"):
    if self.selectedView.getItem(cast[uint32](index - 1)) != nil:
      self.selectedView.getItem(cast[uint32](index)).contentId == self.selectedId
    else:
      false
  self.bindBoolForCollectionTo(selected, "#can_sort_down"):
    if self.selectedView.getItem(cast[uint32](index + 1)) != nil:
      self.selectedView.getItem(cast[uint32](index)).contentId == self.selectedId
    else:
      false
  self.bindBoolForCollectionTo(selected, "#direction_button_visible", self.selectedView.getItem(cast[uint32](index)).contentId == self.selectedId)
  self.bindBoolForCollectionTo(selected, "#has_errors", asPack(self.selectedView.getItem(cast[uint32](index))).report.hasWarnings())
  self.bindBoolForCollectionTo(available, "#can_move", self.availableView.getItem(cast[uint32](index)).contentId == self.selectedId)
  self.bindBoolForCollectionTo(available, "#can_sort_up", false)
  self.bindBoolForCollectionTo(available, "#can_sort_down", false)
  self.bindBoolForCollectionTo(available, "#direction_button_visible", self.availableView.getItem(cast[uint32](index)).contentId == self.selectedId)
  self.bindBoolForCollectionTo(available, "#has_errors", asPack(self.availableView.getItem(cast[uint32](index))).report.hasWarnings())
  self.bindBoolForCollectionTo(selected, "#is_selected", self.selectedView.getItem(cast[uint32](index)).contentId == self.selectedId)
  self.bindBoolForCollectionTo(available, "#is_selected", self.availableView.getItem(cast[uint32](index)).contentId == self.selectedId)
  self.bindBoolForCollectionTo(available, "#is_premium_locked", self.model.isPremiumLocked(asPack(self.availableView.getItem(cast[uint32](index))).manifest))
  self.bindBoolForCollectionTo(selected, "#is_premium_unlocked"):
    let manifest = asPack(self.selectedView.getItem(cast[uint32](index))).manifest
    if manifest.isPremium(): not self.model.isPremiumLocked(manifest) else: false
  self.bindBoolForCollectionTo(available, "#is_premium_unlocked"):
    let manifest = asPack(self.availableView.getItem(cast[uint32](index))).manifest
    if manifest.isPremium(): not self.model.isPremiumLocked(manifest) else: false
  self.bindStringForCollectionTo(selected, "#icon_zip", asPack(self.selectedView.getItem(cast[uint32](index))).zipFolderPath)
  self.bindStringForCollectionTo(available, "#icon_zip", asPack(self.availableView.getItem(cast[uint32](index))).zipFolderPath)
  self.bindStringForCollectionTo(selected, "#icon_file_system", asPack(self.selectedView.getItem(cast[uint32](index))).iconFileSystem)
  self.bindStringForCollectionTo(available, "#icon_file_system", asPack(self.availableView.getItem(cast[uint32](index))).iconFileSystem)
  let invalid = "#invalid_pack_items" & suffix
  self.bindGridSizeTo("#invalid_grid_dimensions" & suffix, (1'i32, self.invalidView.getNumberOfItems()))
  self.bindStringForCollectionTo(invalid, "#description", I18n.get("resourcePack.invalid.description"))
  self.bindStringForCollectionTo(invalid, "#name", Util.getFileName(self.getInvalidResource(index).path))
  self.bindStringForCollectionTo(invalid, "#icon_path", ResourcePack.getDefaultBugItemIconPath())
  self.bindStringForCollectionTo(invalid, "#size", Util.EMPTY_STRING)
  self.bindBoolForCollectionTo(invalid, "#can_move", false)
  self.bindBoolForCollectionTo(invalid, "#is_selected", false)
  self.bindBoolForCollectionTo(invalid, "#is_premium_unlocked", false)
  self.bindStringForCollectionTo(invalid, "#icon_zip", Util.EMPTY_STRING)
  self.bindStringForCollectionTo(invalid, "#icon_file_system", ResourceUtil.stringFromPath(ResourcePack.getDefaultBugItemFileSystem()))

proc nextCycleIconIndex(self: ResourcePacksScreenController) {.impl: "resourcepacksscreencontroller_nextCycleIconIndex".} =
  let index = cast[uint32](self.unk220) + 1
  self.unk220 = cast[int32](index)
  if self.unk224:
    if cast[uint32](self.selectedView.getNumberOfItems()) < index:
      self.unk220 = 0
      self.unk224 = self.availableView.getNumberOfItems() == 0
    return
  if cast[uint32](self.availableView.getNumberOfItems()) <= index:
    self.unk220 = 0
    self.unk224 = true

proc destruct(self: ResourcePacksScreenController) {.impl: "resourcepacksscreencontroller_destruct".} =
  self.dlcPreCheckHandler = nil
  self.unk234.setLen(0)
  self.filterGroup.filters.setLen(0)
  SettingsScreenControllerBase_destruct(self)

proc addStaticScreenVars(self: ResourcePacksScreenController, vars: var JsonValue) {.impl: "resourcepacksscreencontroller_addStaticScreenVars".} =
  vars["$is_pregame"] = toJson(self.model.isPreGame())
  ScreenController_addStaticScreenVars(self, vars)

proc tick(self: ResourcePacksScreenController): uint32 {.impl: "resourcepacksscreencontroller_tick".} =
  result = MinecraftScreenController_tick(self)
  result = self.handleCycleIcon() or result
  for source in self.contentManager[].getSources():
    if source.sourceType == 3 and InvalidResourceSource(source).invalidPacksChanged():
      self.contentManager[].reloadSources()
      result = result or 1
      break
  let pending = cast[uint32](self.unk254)
  self.unk254 = 0
  if self.unk258:
    self.unk258 = false
    let item = self.selectedView.getItem(0)
    if item != nil:
      PackManagerContentSource(item.source).repopulateReports(cast[ptr UIDefRepository](self.model.getUIDefRepo())[])
  result = result or pending

proc handleCycleIcon(self: ResourcePacksScreenController): uint32 {.impl: "resourcepacksscreencontroller_handleCycleIcon".} =
  let now = systemClockNowNs()
  if self.cycleSeconds * 1_000_000_000'i64 >= now - self.lastCycleTime:
    return 0
  self.nextCycleIconIndex()
  self.lastCycleTime = systemClockNowNs()
  1

proc handleGameEventNotification(self: ResourcePacksScreenController, notification: UiGameEventNotification) {.impl: "resourcepacksscreencontroller_handleGameEventNotification".} =
  if int32(notification) == 0xc:
    self.contentManager[].reloadItems()
  ScreenController_handleGameEventNotification(self, notification)

proc getCollectionName(self: ResourcePacksScreenController, bag: UIPropertyBag): string {.impl: "resourcepacksscreencontroller_getCollectionName".} = bag.getString("#collection_name", "")

proc getCollectionIndex(self: ResourcePacksScreenController, bag: UIPropertyBag): int32 {.impl: "resourcepacksscreencontroller_getCollectionIndex".} = bag.getInt("#collection_index", -1)

proc getInvalidResource(self: ResourcePacksScreenController, index: int32): ResourceLocation {.impl: "resourcepacksscreencontroller_getInvalidResource".} =
  asInvalid(self.invalidView.getItem(cast[uint32](index))).location

proc handleSelectedPackClicked(self: ResourcePacksScreenController, bag: UIPropertyBag): uint32 {.impl: "resourcepacksscreencontroller_handleSelectedPackClicked".} =
  if self.model.isPreGame():
    self.selectedId = self.selectedView.getItem(cast[uint32](self.getCollectionIndex(bag))).contentId
  1

proc handleDeselectPack(self: ResourcePacksScreenController): uint32 {.impl: "resourcepacksscreencontroller_handleDeselectPack".} =
  self.selectedId = 0
  1

proc moveResource(self: ResourcePacksScreenController, item: ptr ContentItem, index: int32, listType: PackListType, a3: bool, a4: bool) {.impl: "resourcepacksscreencontroller_moveResource".} =
  if item == nil:
    return
  var moveResult = PackMoveResult(code: 0, productId: Util.EMPTY_STRING)
  discard self.model.getEntitlementManager()
  let pack = asPack(item)
  var dependentSelected = false
  for dependent in pack.dependents:
    if dependent.state == 1:
      dependentSelected = true
  let manifest = pack.manifest
  let locked = self.model.isPremiumLocked(manifest)
  if int32(listType) == 2 and locked:

    moveResult.code = 1
  elif dependentSelected:
    moveResult.code = 5
  else:
    var moved = @[pack]
    if int32(listType) == 2 and a3:
      var i = 0
      while true:
        moveResult.code = self.addDependencies(moved[i], moved, a4)
        if moveResult.code != 0:
          break
        inc i
        if i >= moved.len:
          break
    if moveResult.code == 0:
      for entry in moved:
        if entry.manifest.hasModuleType(ResourceInformationResourceType(3)) or
            entry.manifest.hasModuleType(ResourceInformationResourceType(4)):
          moveResult.code = 7
          break
    if moveResult.code == 0:
      let count = int32(moved.len)
      var i = 0'i32
      while i < self.selectedView.getNumberOfItems():
        asPack(self.selectedView.getItem(cast[uint32](i))).order = cast[uint64](int64(count + i))
        inc i
      for k in 0'i32 ..< count:
        moved[k].state = (if int32(listType) != 2: 2 else: 1)
        moved[k].order = cast[uint64](int64(k))
      self.contentManager[].reloadViews()
  self.handleMovePackResult(moveResult, index, listType)
  self.contentManager[].reloadViews()

proc addDependencies(self: ResourcePacksScreenController, item: PackContentItem, dependencies: var seq[PackContentItem], a2: bool): int32 {.impl: "resourcepacksscreencontroller_addDependencies".} =
  let wanted = item.manifest.getDependentPackIdentities()
  for identity in wanted:
    if identity.id.asString() == ResourcePacksScreenController.ignoredDependency:
      continue
    var found = false
    for dependency in item.dependencies:
      if dependency.manifest.getIdentity() == identity:
        found = true
        break
    if not found and not a2:
      return 4
  var nested = 0'i32
  for dependency in item.dependencies:
    var step: int32
    if not self.model.isPremiumLocked(dependency.manifest):
      var known = false
      for entry in dependencies:
        if entry.manifest.getIdentity() == dependency.manifest.getIdentity():
          known = true
          break
      if not known:
        dependencies.add dependency
        nested = self.addDependencies(dependency, dependencies, a2)
      step = (if nested == 0: 0 else: 6)
    else:
      step = (if a2: 7 else: 1)
    if step == 6:
      return nested
    if step == 1:
      return 4
  nested

proc handleMovePackResult(self: ResourcePacksScreenController, moveResult: PackMoveResult, index: int32, listType: PackListType) {.impl: "resourcepacksscreencontroller_handleMovePackResult".} =
  self.selectedId = 0
  case moveResult.code
  of 1:
    self.showStoreConnectFailedMessage()
  of 3:

    let w = weak(self)
    self.confirmationNoAchievementsDialog(proc (accepted: bool) {.closure, raises: [].} =
      let controller = w.lock()
      if controller != nil and accepted:
        let item =
          if int32(listType) == 2: controller.availableView.getItem(cast[uint32](index))
          else: controller.selectedView.getItem(cast[uint32](index))
        controller.moveResource(item, index, listType, true, false))
  of 4:
    self.showMissingDependencyMessage(index, listType)
  of 5:
    self.displayStandardModalPopup("resourcePack.requiredDependency.title", "resourcePack.requiredDependency.body", ModalScreenButtonMode(1), proc (accepted: bool) {.closure, raises: [].} = discard)
  of 6:
    let item = asPack(self.availableView.getItem(cast[uint32](index)))
    self.model.navigateToPurchaseOfferScreen(item.manifest.getIdentity().id, StoreNavigationOrigin(1))
  of 7:
    self.displayStandardModalPopup("resourcePack.error.plugin_removal.title", "resourcePack.error.plugin_removal.body", ModalScreenButtonMode(1), proc (accepted: bool) {.closure, raises: [].} = discard)
  else:
    discard

proc handleSelectedPackMoveClicked(self: ResourcePacksScreenController, bag: UIPropertyBag): uint32 {.impl: "resourcepacksscreencontroller_handleSelectedPackMoveClicked".} =
  let listType = self.getPackListType(bag)
  let index = self.getCollectionIndex(bag)
  var item: ptr ContentItem
  var source: PackListType
  if int32(listType) == 2:
    let manifest = asPack(self.availableView.getItem(cast[uint32](index))).manifest
    if manifest.isPremium() and self.model.isPremiumOwnedMissing(manifest.getIdentity()):
      self.selectedId = 0

      return 1
    item = self.availableView.getItem(cast[uint32](index))
    source = PackListType(2)
  else:
    item = self.selectedView.getItem(cast[uint32](index))
    source = PackListType(1)
  self.moveResource(item, index, source, true, false)
  1

proc getPackListType(self: ResourcePacksScreenController, bag: UIPropertyBag): PackListType {.impl: "resourcepacksscreencontroller_getPackListType".} =
  let name = self.getCollectionName(bag)
  let suffix = self.unk20c
  let selected = "#selected_pack_items" & suffix
  let available = "#available_pack_items" & suffix
  if name == selected:
    PackListType(1)
  elif name == available:
    PackListType(2)
  else:
    PackListType(3)

proc handleAvailablePackClicked(self: ResourcePacksScreenController, bag: UIPropertyBag): uint32 {.impl: "resourcepacksscreencontroller_handleAvailablePackClicked".} =
  if self.model.isPreGame():
    self.selectedId = self.availableView.getItem(cast[uint32](self.getCollectionIndex(bag))).contentId
  1

proc handleSortPackClicked(self: ResourcePacksScreenController, bag: UIPropertyBag, a1: int32): uint32 {.impl: "resourcepacksscreencontroller_handleSortPackClicked".} =
  let index = self.getCollectionIndex(bag)
  let item = asPack(self.selectedView.getItem(cast[uint32](index)))
  let other = asPack(self.selectedView.getItem(cast[uint32](index +% a1)))
  if other != nil:
    let order = item.order
    item.order = other.order
    other.order = order
  self.contentManager[].reloadViews()
  1

proc handleInvalidPackClicked(self: ResourcePacksScreenController, bag: UIPropertyBag): uint32 {.impl: "resourcepacksscreencontroller_handleInvalidPackClicked".} =
  let index = self.getCollectionIndex(bag)
  self.model.navigateToManifestValidationScreen(self.getInvalidResource(index), nil)
  1

proc handleReportErrorsClicked(self: ResourcePacksScreenController, bag: UIPropertyBag): uint32 {.impl: "resourcepacksscreencontroller_handleReportErrorsClicked".} =
  let index = self.getCollectionIndex(bag)
  let view = if int32(self.getPackListType(bag)) == 2: self.availableView else: self.selectedView
  let item = asPack(view.getItem(cast[uint32](index)))
  self.model.navigateToManifestValidationScreen(item.manifest.getLocation(), item)
  1

proc getAvailableSize(self: ResourcePacksScreenController, index: int32): string {.impl: "resourcepacksscreencontroller_getAvailableSize".} =
  let item = asPack(self.availableView.getItem(cast[uint32](index)))
  if not self.model.isPremiumLocked(item.manifest) and int32(item.manifest.getPackCategory()) != 1 and item.size != 0:
    return Util.getFilesizeString(item.size)
  Util.EMPTY_STRING

proc getCyclingIconPath(self: ResourcePacksScreenController): string {.impl: "resourcepacksscreencontroller_getCyclingIconPath".} =
  let view = if self.unk224: self.selectedView else: self.availableView
  if cast[uint32](self.unk220) < cast[uint32](view.getNumberOfItems()):
    let current = if self.unk224: self.selectedView else: self.availableView
    return asPack(current.getItem(cast[uint32](self.unk220))).iconPath
  ResourcePack.getDefaultItemIconPath()

proc getCyclingIconFileSystem(self: ResourcePacksScreenController): string {.impl: "resourcepacksscreencontroller_getCyclingIconFileSystem".} =
  let view = if self.unk224: self.selectedView else: self.availableView
  if cast[uint32](self.unk220) < cast[uint32](view.getNumberOfItems()):
    let current = if self.unk224: self.selectedView else: self.availableView
    return asPack(current.getItem(cast[uint32](self.unk220))).iconFileSystem
  ResourceUtil.stringFromPath(ResourcePack.getDefaultItemFileSystem())

proc getCyclingIconZip(self: ResourcePacksScreenController): string {.impl: "resourcepacksscreencontroller_getCyclingIconZip".} =
  let view = if self.unk224: self.selectedView else: self.availableView
  if cast[uint32](self.unk220) < cast[uint32](view.getNumberOfItems()):
    let current = if self.unk224: self.selectedView else: self.availableView
    return asPack(current.getItem(cast[uint32](self.unk220))).zipFolderPath
  Util.EMPTY_STRING

proc handleSelectPackResult(self: ResourcePacksScreenController, selectResult: PackSelectResult, bag: UIPropertyBag) {.impl: "resourcepacksscreencontroller_handleSelectPackResult".} =
  if int32(selectResult) == 2:
    self.showDataPackWarningMessage()

proc showDataPackWarningMessage(self: ResourcePacksScreenController) {.impl: "resourcepacksscreencontroller_showDataPackWarningMessage".} =
  var data = ModalScreenData()
  data.title = "resourcePack.warning.title"
  data.message = "resourcePack.warning.body"
  data.firstButton = "gui.ok"
  data.buttonMode = ModalScreenButtonMode(1)
  self.displayCustomModalPopup(data, nil)

proc showStoreConnectFailedMessage(self: ResourcePacksScreenController) {.impl: "resourcepacksscreencontroller_showStoreConnectFailedMessage".} =
  self.displayStandardModalPopup("store.connection.failed.title", "store.connection.failed.body", ModalScreenButtonMode(1), proc (accepted: bool) {.closure, raises: [].} = discard)

proc showMissingDependencyMessage(self: ResourcePacksScreenController, index: int32, listType: PackListType) {.impl: "resourcepacksscreencontroller_showMissingDependencyMessage".} =
  var data = ModalScreenData()
  data.message = "resourcePack.missingDependency.body"
  data.title = "resourcePack.missingDependency.title"
  data.firstButton = "options.continue"
  data.secondButton = "options.goBack"

  let w = weak(self)
  self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} =
    let controller = w.lock()
    if controller != nil:
      let item =
        if int32(listType) == 2: controller.availableView.getItem(cast[uint32](index))
        else: controller.selectedView.getItem(cast[uint32](index))
      if accepted:
        controller.moveResource(item, index, listType, true, true)
      else:
        controller.selectedId = item.contentId)
