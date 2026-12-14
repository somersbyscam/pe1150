import api
import game/components/componentstypes
import ui/controllers/controlbindings
import ui/controllers/contentaccess
import ui/controllers/screenproperties

proc construct(self: StorageDependencyScreenController, model: MinecraftScreenModel, contentManager: var ContentManager, items: var seq[ptr ContentItem]) {.impl: "storagedependencyscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.contentManager = addr contentManager
  self.items = addr items
  self.dependencies = @[]
  self.registerBindings()
  self.setExitBehavior(ScreenExitBehavior(3))

proc isPackType(item: ptr ContentItem): bool =
  (cast[uint64](int64(item.contentType)) - 3'u64) <= 1'u64

proc dependentPack(self: StorageDependencyScreenController, index: int32, bag: UIPropertyBag): PackContentItem =
  let parent = self.getAdditionalCollectionIndex(bag, "dependency_panel")
  self.dependencies[parent].dependencies[index]

proc registerBindings(self: StorageDependencyScreenController) {.impl: "storagedependencyscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  let always = proc (): bool {.closure, raises: [].} = true
  let alwaysAt = proc (index: int32): bool {.closure, raises: [].} = true
  self.bindString(bindingHash("#dependency_label_text"), proc (): string {.closure, raises: [].} =
    if self.dependencies.len != 0:
      return "storageManager.dependency.warningText"
    let count = self.items[].len
    if count == 0:
      return "storageManager.dependency.noItems"
    var text = ""
    text.add $uint32(count)
    text.add " "
    if count == 1:
      text.add I18n.get("storageManager.title.item.single")
    else:
      text.add I18n.get("storageManager.title.item.plural")
    I18n.get("storageManager.dependency.doneText", @[text]), always)
  self.bindInt(bindingHash("#dependency_length"), proc (): int32 {.closure, raises: [].} = int32(self.dependencies.len), always)
  self.bindStringForCollection(bindingHash("#sub_dependency_name"), bindingHash("dependency_panel"), proc (index: int32): string {.closure, raises: [].} =
    self.dependencies[index].name, alwaysAt)
  self.bindStringForCollection(bindingHash("#sub_dependency_version"), bindingHash("dependency_panel"), proc (index: int32): string {.closure, raises: [].} =
    I18n.get("storageManager.version") & self.dependencies[index].manifest.getIdentity().version.asString(), alwaysAt)
  self.bindStringForCollection(bindingHash("#sub_dependency_description"), bindingHash("dependency_panel"), proc (index: int32): string {.closure, raises: [].} =
    self.dependencies[index].description, alwaysAt)
  self.bindStringForCollection(bindingHash("#sub_dependency_size"), bindingHash("dependency_panel"), proc (index: int32): string {.closure, raises: [].} =
    Util.getFilesizeString(self.dependencies[index].size), alwaysAt)
  self.bindStringForCollection(bindingHash("#dependency_texture"), bindingHash("dependency_panel"), proc (index: int32): string {.closure, raises: [].} =
    self.dependencies[index].iconPath, alwaysAt)
  self.bindStringForCollection(bindingHash("#dependency_texture_zip"), bindingHash("dependency_panel"), proc (index: int32): string {.closure, raises: [].} =
    self.dependencies[index].zipFolderPath, alwaysAt)
  self.bindStringForCollection(bindingHash("#dependency_texture_file_system"), bindingHash("dependency_panel"), proc (index: int32): string {.closure, raises: [].} =
    self.dependencies[index].iconFileSystem, alwaysAt)
  self.bindIntForCollection(bindingHash("#dependent_packs_length"), bindingHash("dependency_panel"), proc (index: int32): int32 {.closure, raises: [].} =
    if index < 0 or int32(self.dependencies.len) <= index:
      return 0
    int32(self.dependencies[index].dependencies.len), alwaysAt)
  self.bindForCollection(bindingHash("#sub_dependent_packs_name"), bindingHash("dependent_packs_panel"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    bag.setProp(name, self.dependentPack(index, bag).name))
  self.bindForCollection(bindingHash("#sub_dependent_packs_version"), bindingHash("dependent_packs_panel"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let label = I18n.get("storageManager.version")
    bag.setProp(name, label & self.dependentPack(index, bag).manifest.getIdentity().version.asString()))
  self.bindForCollection(bindingHash("#sub_dependent_packs_description"), bindingHash("dependent_packs_panel"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    bag.setProp(name, self.dependentPack(index, bag).description))
  self.bindForCollection(bindingHash("#sub_dependent_packs_size"), bindingHash("dependent_packs_panel"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    bag.setProp(name, toJson(self.dependentPack(index, bag).size)))
  self.bindForCollection(bindingHash("#dependent_packs_texture"), bindingHash("dependent_packs_panel"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    bag.setProp(name, self.dependentPack(index, bag).iconPath))
  self.bindForCollection(bindingHash("#dependent_packs_texture_zip"), bindingHash("dependent_packs_panel"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    bag.setProp(name, self.dependentPack(index, bag).zipFolderPath))
  self.bindForCollection(bindingHash("#dependent_packs_texture_file_system"), bindingHash("dependent_packs_panel"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    bag.setProp(name, self.dependentPack(index, bag).iconFileSystem))
  self.registerButtonClickHandler(int16(self.getNameId("button.remove_pack_button")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =

    let pack = self.dependencies[getInt(bag, "#collection_index", -1)]
    for dependency in pack.dependencies:
      let list = self.items
      var keep = list[].len
      for i in 0 ..< list[].len:
        if list[][i].contentId == dependency.contentId:
          keep = i
          break
      for i in keep + 1 ..< list[].len:
        if list[][i].contentId != dependency.contentId:
          list[][keep] = list[][i]
          inc keep

      list[].delete(keep)
    self.populateDependencies()
    UiViewRequest(1))

proc destruct(self: StorageDependencyScreenController) {.impl: "storagedependencyscreencontroller_destruct".} =
  discard

proc createDepdendencyPopup(self: StorageDependencyScreenController, callback: proc (a0: bool) {.closure, raises: [].}): int32 {.impl: "storagedependencyscreencontroller_createDepdendencyPopup".} =
  let self {.cursor.} = self
  self.populateDependencies()
  if self.dependencies.len == 0:
    callback(true)
    self.dependencies.setLen(0)
    return 0
  let bag = newUIPropertyBag()
  bag.setProp("name", "popup_dialog")
  bag.setProp("exclusive", true)
  bag.setProp("control_id", "storage_dependency_popup")
  bag.setProp("#modal_title_text", "storageManager.dependency.titleText")
  bag.setProp("#modal_second_button_text", "gui.cancel")
  self.controlFactoryCreateCallback("popup_dialog_factory", bag)
  self.modalCallback = proc (accepted: bool) {.closure, raises: [].} =
    callback(accepted)
    self.dependencies.setLen(0)
  1

proc populateDependencies(self: StorageDependencyScreenController) {.impl: "storagedependencyscreencontroller_populateDependencies".} =
  self.dependencies.setLen(0)
  self.contentManager[].populateDependencies()
  for item in self.items[]:
    if isPackType(item):
      self.populateAllDependencies(asPack(item).dependents)

proc populateAllDependencies(self: StorageDependencyScreenController, items: seq[Unowned[PackContentItem]]) {.impl: "storagedependencyscreencontroller_populateAllDependencies".} =
  for pack in items:
    if pack.isNil or (int64(pack.flags) and 1) != 0:
      continue
    var known = false
    for item in self.items[]:
      if item.contentId == pack.contentId:
        known = true
        break
    if not known:
      for other in self.dependencies:
        if other.contentId == pack.contentId:
          known = true
          break
    if known:
      continue
    self.dependencies.add pack
    self.populateAllDependencies(pack.dependents)

proc getAdditionalCollectionIndex(self: StorageDependencyScreenController, bag: UIPropertyBag, collectionName: string): int32 {.impl: "storagedependencyscreencontroller_getAdditionalCollectionIndex".} =
  var collections = jsonNull()
  if not bag.bag.json.isNull() and bag.bag.json.isObject():
    collections = bag.bag.json.cget("#collections")
  collections.mget(collectionName).asInt(-1)
