import api
import game/components/componentstypes
import ui/controllers/screenproperties
import ui/controllers/containerevents
import ui/controllers/contentaccess

proc hasSub(s: string, sub: string): bool {.raises: [].} =
  if sub.len > s.len:
    return false
  for start in 0 .. s.len - sub.len:
    var same = true
    for k in 0 ..< sub.len:
      if s[start + k] != sub[k]:
        same = false
        break
    if same:
      return true
  false

proc sortedTabs(self: StorageManagementScreenController): seq[StorageManagementScreenControllerContentTab] {.raises: [].} =
  result = self.tabs
  stdSort(result, proc (a, b: StorageManagementScreenControllerContentTab): bool =
    b.view.getTotalSize() < a.view.getTotalSize())

proc registerTabBindings(self: StorageManagementScreenController, tabIndex: int) {.raises: [].} =
  let self {.cursor.} = self

  let name = self.tabs[tabIndex].name
  let view = self.tabs[tabIndex].view
  let panel = name & "_panel"
  self.bindBoolTo("#" & name & "_visible", view.getNumberOfItems() != 0)
  self.bindIntTo("#" & name & "_length", view.getNumberOfItems())
  self.bindStringTo("#" & name & "_size"):
    let count = view.getNumberOfItems()
    let total = view.getTotalSize()
    var params: seq[string]
    var key = "storageManager.mainSizeLabel"
    params.add Util.getFilesizeString(total)
    if count != 1:
      key = "storageManager.mainSizeLabelPlural"
      params.add $cast[uint32](count)
    I18n.get(key, params)
  self.bindBoolTo("#" & name & "_warning"):
    var found = false
    var i = 0'u32
    while i < cast[uint32](view.getNumberOfItems()):
      let item = view.getItem(i)
      if (item.unk20 and 0x40) != 0 and asPack(item).report.hasWarnings():
        found = true
        break
      inc i
    found
  self.bindBoolTo("#" & name & "_error"):
    var found = false
    var i = 0'u32
    while i < cast[uint32](view.getNumberOfItems()):
      let item = view.getItem(i)
      if (item.unk20 and 0x40) != 0 and asPack(item).report.hasErrors():
        found = true
        break
      inc i
    found
  self.bindBoolTo("#" & name & "_update", false)
  self.registerToggleChangeEventHandler(int16(self.getNameId("#" & name & "_tab")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.tabs[tabIndex].expanded = data.state
    UiViewRequest(1))
  self.bindStringForCollectionTo("#sub_" & name & "_name", panel, view.getItem(cast[uint32](index)).name)
  self.bindBoolForCollectionTo("#sub_" & name & "_valid", panel, (int64(view.getItem(cast[uint32](index)).flags) and 2) == 0)
  self.bindStringForCollectionTo("#sub_" & name & "_version", panel):
    if (view.getItem(cast[uint32](index)).unk20 and 0x10) == 0:
      ""
    else:
      I18n.get("storageManager.version") & asManifest(view.getItem(cast[uint32](index))).manifest.getIdentity().version.asString()
  self.bindStringForCollectionTo("#sub_" & name & "_description", panel, view.getItem(cast[uint32](index)).description)
  self.bindStringForCollectionTo("#sub_" & name & "_size", panel, Util.getFilesizeString(view.getItem(cast[uint32](index)).size))
  self.bindStringForCollectionTo("#sub_" & name & "_date", panel):
    let item = view.getItem(cast[uint32](index))
    if (item.unk20 and 4) != 0:

      if int64(item.contentType) == 1: asWorld(item).date else: asManifest(item).zipFolderPath
    elif (item.unk20 and 0x20) != 0:
      asManifest(item).manifest.getIdentity().version.asString()
    else:
      ""
  self.bindBoolForCollectionTo("#" & name & "_checkVisible", panel, self.unk1fc)
  self.bindBoolForCollectionTo("#" & name & "_isSelected", panel):
    let item = view.getItem(cast[uint32](index))
    var selected = false
    for entry in self.selectedItems:
      if entry == item:
        selected = true
        break
    selected
  self.bindBoolForCollectionTo("#" & name & "_optionsVisible", panel):
    let item = view.getItem(cast[uint32](index))
    var selected = false
    for entry in self.selectedItems:
      if entry == item:
        selected = true
        break
    if not selected or self.unk1fc:
      false
    else:
      if self.unk1f9:
        self.unk1f8 = true
        self.unk1f9 = false
      not self.unk208
  self.registerToggleChangeEventHandler(int16(self.getNameId(name & "_item_dropdown")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    if data.state:
      if not self.unk1fc:
        self.selectedItems.setLen(0)
        self.unk1f9 = true
      self.unk208 = false
      self.selectedItems.add view.getItem(cast[uint32](data.index))
    else:
      self.unk208 = false
      let item = view.getItem(cast[uint32](data.index))
      var i = 0
      while i < self.selectedItems.len:
        if self.selectedItems[i] == item:
          self.selectedItems[i] = self.selectedItems[^1]
          self.selectedItems.setLen(self.selectedItems.len - 1)
        inc i
    UiViewRequest(0))
  self.bindStringForCollectionTo("#" & name & "_texture", panel):
    let item = view.getItem(cast[uint32](index))
    if (item.unk20 and 0x10) == 0: "" else: asManifest(item).iconPath
  self.bindStringForCollectionTo("#" & name & "_texture_zip", panel):
    let item = view.getItem(cast[uint32](index))
    if (item.unk20 and 0x10) == 0: "" else: asManifest(item).zipFolderPath
  self.bindStringForCollectionTo("#" & name & "_texture_file_system", panel):
    let item = view.getItem(cast[uint32](index))
    if (item.unk20 and 0x10) == 0: "" else: asManifest(item).iconFileSystem
  self.bindBoolForCollectionTo("#sub_" & name & "_warning", panel):
    let item = view.getItem(cast[uint32](index))
    if (item.unk20 and 0x40) == 0: false else: asPack(item).report.hasWarnings()
  self.bindBoolForCollectionTo("#sub_" & name & "_error", panel):
    let item = view.getItem(cast[uint32](index))
    if (item.unk20 and 0x40) == 0: false else: asPack(item).report.hasErrors()
  self.bindBoolForCollectionTo("#sub_" & name & "_update", panel, false)
  self.bindStringForCollectionTo("#pack_info_texture", panel):
    let item = view.getItem(cast[uint32](index))
    if (item.unk20 and 0x40) != 0 and asPack(item).report.hasWarnings():
      "textures/gui/newgui/WarningGlyph"
    elif (item.unk20 and 0x40) != 0 and asPack(item).report.hasErrors():
      "textures/gui/newgui/ErrorGlyph"
    else:
      "textures/gui/newgui/Caution"
  self.bindBoolForCollectionTo("#sub_" & name & "_warning_button", panel):
    let item = view.getItem(cast[uint32](index))
    if (item.unk20 and 0x40) == 0:
      false
    elif asPack(item).report.hasWarnings():
      true
    else:
      asPack(item).report.hasErrors()

proc construct(self: StorageManagementScreenController, model: MinecraftScreenModel, contentManager: var ContentManager) {.impl: "storagemanagementscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a5 = false
  self.contentManager = addr contentManager
  self.selectedItems = @[]
  self.tabs = @[]
  self.unk1e8 = nil
  self.unk1f8 = false
  self.unk1f9 = false
  self.unk1fa = false
  self.unk1fb = false
  self.unk1fc = false
  self.unk200 = ""
  self.unk204 = ""
  self.unk208 = false
  self.registerBindings()
  self.setExitBehavior(ScreenExitBehavior(3))
  let dependency = newStorageDependencyScreenController(self.model, self.contentManager[], self.selectedItems)
  self.registerSubController(dependency)
  self.dependencyController = dependency

proc registerBindings(self: StorageManagementScreenController) {.impl: "storagemanagementscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  let manager = self.contentManager
  self.views[0] = unowned(manager[].getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    int64(item.contentType) == 1))
  self.views[1] = unowned(manager[].getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    if int64(item.contentType) != 2:
      return false
    let manifest = asManifest(item).manifest
    if manifest == nil:
      return false
    not self.model.isPremiumLocked(manifest)))
  self.views[2] = unowned(manager[].getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    if int64(item.contentType) != 3 or (int64(item.flags) and 0x10) == 0:
      return false
    let manifest = asManifest(item).manifest
    if int32(manifest.getPackCategory()) == 1:
      return false
    if manifest.isHidden():
      return false
    if self.model.isPremiumLocked(manifest):
      return false
    manifest.getPackSize() != 0))
  self.views[3] = unowned(manager[].getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    if int64(item.contentType) != 4 or (int64(item.flags) and 0x10) == 0:
      return false
    let manifest = asManifest(item).manifest
    if int32(manifest.getPackCategory()) == 1:
      return false
    if manifest.isHidden():
      return false
    if self.model.isPremiumLocked(manifest):
      return false
    manifest.getPackSize() != 0))
  self.views[4] = unowned(manager[].getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    int64(item.contentType) == 5))
  self.views[5] = unowned(manager[].getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    if (int64(item.flags) and 1) == 0:
      return false
    if int64(item.contentType) != 3:
      return true
    not self.model.isPremiumLocked(asManifest(item).manifest)))

  var misc: ref ContentItem
  new(misc)
  misc.name = I18n.get("storageManager.miscellaneous")
  misc.description = ""
  misc.size = 0
  misc.unk20 = 2
  misc.flags = ContentFlags(0)
  misc.source = nil
  self.views[5].createItemCollection(misc, proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    if (int64(item.flags) and 1) != 0:
      return true
    if int64(item.contentType) == 2:
      return self.model.isPremiumLocked(asManifest(item).manifest)
    if int64(item.contentType) != 3:
      return false
    let manifest = asManifest(item).manifest
    if not self.model.isPremiumLocked(manifest):
      return false
    int32(manifest.getPackOrigin()) != 1)
  self.views[6] = unowned(manager[].getContentView(proc (item: ptr ContentItem): bool {.closure, raises: [].} =
    if hasSub(Util.toLower(item.name), self.unk204):
      return true
    hasSub(Util.toLower(item.description), self.unk204)))
  for i in 0 .. 5:
    self.views[6].addViewSource(self.views[i])
  self.views[6].reload()
  self.tabs = @[
    StorageManagementScreenControllerContentTab(name: "world", view: self.views[0], expanded: false),
    StorageManagementScreenControllerContentTab(name: "world_template", view: self.views[1], expanded: false),
    StorageManagementScreenControllerContentTab(name: "resource", view: self.views[2], expanded: false),
    StorageManagementScreenControllerContentTab(name: "behavior", view: self.views[3], expanded: false),
    StorageManagementScreenControllerContentTab(name: "skin", view: self.views[4], expanded: false),
    StorageManagementScreenControllerContentTab(name: "cache", view: self.views[5], expanded: false),
    StorageManagementScreenControllerContentTab(name: "search", view: self.views[6], expanded: false)]
  for tab in self.tabs:
    tab.view.setSortFunc(proc (a: ptr ContentItem, b: ptr ContentItem): bool {.closure, raises: [].} =
      b.size < a.size)
  self.registerToggleChangeEventHandler(int16(self.getNameId("navigation_tab")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    if data.state:
      if toggleBag(data).getString("#panel_title", "") == "menu.storageManagement":
        self.loadData()
    UiViewRequest(0))
  self.bindBoolTo("#category_panel_visible", not self.unk1fa)
  self.bindBoolTo("#search_panel_visible", self.unk1fa)
  self.bindBoolTo("#delete_button_enabled", self.selectedItems.len != 0)
  self.bindForGlobal(initStringHash("#storage_panel_length"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let tabs = self.sortedTabs()
    var panels: seq[string]
    if self.unk1a5:
      for tab in tabs:
        if tab.view.getNumberOfItems() != 0 and tab.name != "search":
          panels.add tab.name & "_panel"
    bag.set(name, panels))
  self.bindBoolForCollectionTo("#storage_dropdown", "storage_panel"):
    let tabs = self.sortedTabs()
    var position = 0'i32
    var expanded = false
    for tab in tabs:
      if tab.view.getNumberOfItems() != 0 and tab.name != "search":
        if position == index:
          expanded = tab.expanded
          break
        inc position
    expanded
  self.bindBoolTo("#multiselectEnabled", self.unk1fc)
  self.registerToggleChangeEventHandler(int16(self.getNameId("toggle.enableMultiselect")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.unk1fc = data.state
    self.selectedItems.setLen(0)
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.deselect_resource")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.selectedItems.setLen(0)
    UiViewRequest(1))
  for i in 0 ..< self.tabs.len:
    self.registerTabBindings(i)
  self.bindBoolForCollectionTo("#sub_resource_generate_texture_list_button_visible", "resource_panel"):
    let item = self.views[2].getItem(cast[uint32](index))
    if (item.unk20 and 0x10) == 0: false else: not asManifest(item).manifest.isPremium()
  self.bindStringForCollectionTo("#sub_world_game_type", "world_panel",
    GameTypeConv.gameTypeToString(asWorld(self.views[0].getItem(cast[uint32](index))).gameType))

  self.bindStringForCollectionTo("#sub_world_template_game_type", "world_template_panel",
    GameTypeConv.gameTypeToString(asWorldTemplate(self.views[1].getItem(cast[uint32](index))).gameType))
  self.bindStringForCollectionTo("#sub_world_template_game_type", "world_template_panel",
    GameTypeConv.gameTypeToString(asWorldTemplate(self.views[1].getItem(cast[uint32](index))).gameType))
  self.bindStringForCollectionTo("#world_icon_texture", "world_panel"):
    let item = asWorld(self.views[0].getItem(cast[uint32](index)))
    if item.iconPath.len != 0: item.iconPath else: "textures/gui/newgui/LoadingWorldDemoScreen"
  self.bindStringForCollectionTo("#world_icon_texture_file", "world_panel"):
    let item = asWorld(self.views[0].getItem(cast[uint32](index)))
    ResourceUtil.stringFromPath(ResourceFileSystem(if item.iconPath.len != 0: 2 else: 0))
  self.bindStringForCollectionTo("#world_template_icon_texture", "world_template_panel"):
    let item = asManifest(self.views[1].getItem(cast[uint32](index)))
    if item.iconPath.len != 0: item.iconPath else: "textures/gui/newgui/LoadingWorldDemoScreen"
  self.bindStringForCollectionTo("#world_template_icon_texture_file", "world_template_panel"):
    let item = asManifest(self.views[1].getItem(cast[uint32](index)))
    ResourceUtil.stringFromPath(ResourceFileSystem(if item.iconPath.len != 0: 2 else: 0))
  self.bindStringTo("#search_box_text", self.unk200)
  self.registerButtonClickHandler(int16(self.getNameId("button.searchClear")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk200.setLen(0)
    self.unk1fa = false
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("search_control")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    self.unk200 = bagTextEditValue(propertyBag(data))
    if self.unk200.len != 0:
      self.unk1fa = true
      self.unk204 = Util.toLower(self.unk200)
      self.views[6].reload()
    else:
      self.unk1fa = false
    UiViewRequest(1))
  self.bindForGlobal(initStringHash("#search_panel_length"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    var panels: seq[string]
    if self.views[6] != nil:

      let kinds = [("world", 1'i64, 0'i64), ("world_template", 2'i64, 0'i64), ("resource", 3'i64, 0'i64),
        ("behavior", 4'i64, 0'i64), ("skin", 5'i64, 0'i64), ("cache", 0'i64, 1'i64), ("cache", 6'i64, 0'i64)]
      var i = 0'u32
      while i < cast[uint32](self.views[6].getNumberOfItems()):
        let item = self.views[6].getItem(i)
        for kind in kinds:
          let matches =
            if kind[2] != 0: (int64(item.flags) and kind[2]) != 0
            else: int64(item.contentType) == kind[1]
          if matches:
            panels.add kind[0]
            break
        inc i
    bag.set(name, panels))
  self.registerButtonClickHandler(int16(self.getNameId("button.generateTextureList")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    for item in self.selectedItems:
      let source = item.source
      if source.sourceType == 1 and (item.unk20 and 0x10) != 0:
        let pack = PackManagerContentSource(source).repository.getResourcePackForPackId(asManifest(item).manifest.getIdentity())
        if pack != nil:
          pack.generateTextureList()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.deleteResources")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    UiViewRequest(self.deleteButtonPressed()))
  self.registerButtonClickHandler(int16(self.getNameId("button.warningDependency")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    for item in self.selectedItems:
      if (item.unk20 and 0x40) != 0:
        self.model.navigateToManifestValidationScreen(asPack(item).manifest.getLocation(), asPack(item))
      elif (item.unk20 and 8) != 0:
        self.model.navigateToManifestValidationScreen(asInvalid(item).location, nil)
    UiViewRequest(0))

proc destruct(self: StorageManagementScreenController) {.impl: "storagemanagementscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc tick(self: StorageManagementScreenController): uint32 {.impl: "storagemanagementscreencontroller_tick".} =
  let base = MinecraftScreenController_tick(self)
  if self.unk1fb:
    self.unk1fb = false
    discard self.deleteSelectedResources()
  if self.unk1f8:
    self.unk1e8("item_button_panel")
    self.unk1f8 = false
  let pending = self.unk1e0
  self.unk1e0 = 0
  base or pending

proc deleteSelectedResources(self: StorageManagementScreenController): uint32 {.impl: "storagemanagementscreencontroller_deleteSelectedResources".} =
  let count = cast[uint32](self.selectedItems.len)
  if count != 0:
    var data = ModalScreenData()
    data.messageParams = @["\n\n" & I18n.get("storageManager.delete.content.redownload")]
    var title = ""
    title.add $count
    title.add " "
    title.add I18n.get(if count != 1: "storageManager.title.item.plural" else: "storageManager.title.item.single")
    data.titleParams = @[title]
    data.message = "storageManager.delete.content"
    data.title = "storageManager.delete.title"
    data.firstButton = "storageManager.delete.confirm"
    data.secondButton = "gui.cancel"

    let w = weak(self)
    self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} =
      let controller = w.lock()
      if controller != nil:
        if accepted:
          controller.contentManager[].deleteContent2(controller.selectedItems)
          controller.selectedItems.setLen(0)
        elif not controller.unk1fc:
          controller.selectedItems.setLen(0))
  0

proc setViewCommand(self: StorageManagementScreenController, command: var ScreenViewCommand) {.impl: "storagemanagementscreencontroller_setViewCommand".} =
  self.unk1e8 = command.scrollToControl

proc loadData(self: StorageManagementScreenController) {.impl: "storagemanagementscreencontroller_loadData".} =
  self.contentManager[].reloadSources()
  if not self.unk1a5:
    discard self.contentManager[].loadContent(ContentType(3), ContentFlags(0x10))
    discard self.contentManager[].loadContent(ContentType(3), ContentFlags(1))
    discard self.contentManager[].loadContent(ContentType(4), ContentFlags(0x10))
    discard self.contentManager[].loadContent(ContentType(4), ContentFlags(1))
    discard self.contentManager[].loadContent(ContentType(1), ContentFlags(0))
    discard self.contentManager[].loadContent(ContentType(2), ContentFlags(0))
    self.contentManager[].populateDependencies()
    var filter: InvalidPacksFilterGroup
    discard filter.addFilter(PackType(0)).addFilter(PackType(2)).addFilter(PackType(1)).addFilter(PackType(3))
    discard self.contentManager[].loadContent(filter)
    self.unk1a5 = true

proc deselectPacks(self: StorageManagementScreenController) {.impl: "storagemanagementscreencontroller_deselectPacks".} =
  self.selectedItems.setLen(0)

proc deleteButtonPressed(self: StorageManagementScreenController): uint32 {.impl: "storagemanagementscreencontroller_deleteButtonPressed".} =
  let self {.cursor.} = self
  self.unk208 = true
  cast[uint32](self.dependencyController.createDepdendencyPopup(proc (accepted: bool) {.closure, raises: [].} =
    if accepted:
      self.unk1fb = true
    elif not self.unk1fc:
      self.selectedItems.setLen(0)))

proc isSelected(self: StorageManagementScreenController, item: ptr ContentItem): bool {.impl: "storagemanagementscreencontroller_isSelected".} =
  for selected in self.selectedItems:
    if selected == item:
      return true
  false

proc deselectItem(self: StorageManagementScreenController, item: ptr ContentItem) {.impl: "storagemanagementscreencontroller_deselectItem".} =
  var i = 0
  while i < self.selectedItems.len:
    let current = self.selectedItems[i]
    if current == item:
      self.selectedItems[i] = self.selectedItems[^1]
      self.selectedItems.setLen(self.selectedItems.len - 1)
    i = i + 1
