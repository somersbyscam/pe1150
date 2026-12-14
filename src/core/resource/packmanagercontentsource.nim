import api
import game/components/componentstypes
import core/util/jsontext
import core/resource/coreresourceutil

proc newItem(self: PackManagerContentSource, model: PackModel, state: int32): PackContentItem =
  result = PackContentItem()
  result.unk20 = 0x50
  result.source = self
  result.report = newPackReport()
  result.originalReport = newPackReport()
  result.state = state
  result.manifest = model.manifest
  result.report[] = model.report[]

proc load(self: PackManagerContentSource) {.impl: "packmanagercontentsource_load".} =
  self.packItems.setLen(0)
  for data in self.packData:
    data.items.setLen(0)
    var selected: seq[PackModel]
    var available: seq[PackModel]
    let stream = openTextInput(data.path)
    PacksModelFactory.loadPacks(stream, data.source, selected, available, self.manifestFactory[], self.entitlementManager)
    fstreamDestroy(stream)
    var index = 0'u64
    for model in selected:
      let item = self.newItem(model, 1)
      item.order = index
      inc index
      data.items.add unowned(item)
      self.packItems.add item
    for model in available:
      let item = self.newItem(model, 2)
      data.items.add unowned(item)
      self.packItems.add item
    for item in data.items:

      item.lastModified = item.manifest.getLastModifiedDate()

proc generateItems(self: PackManagerContentSource): seq[ref ContentItem] {.impl: "packmanagercontentsource_generateItems".} =
  var index = 0
  for data in self.packData:
    for slot in 0 ..< data.items.len:

      let item = newPackContentItem(self.packItems[index])
      inc index
      item.contentType = data.contentType
      item.flags = self.flags
      let manifest = item.manifest
      item.name = I18n.get(manifest.getName())
      item.description = manifest.getDescription()
      item.size = manifest.getPackSize()
      item.iconFileSystem = ResourceUtil.stringFromPath(manifest.getFileSystemFromOrigin())
      item.zipFolderPath = manifest.getZipFolderPath()
      item.iconPath = manifest.generateIconPath()
      item.originalReport[] = item.report[]
      data.items[slot] = unowned(item)
      result.add item
  self.reloadDependencies()

proc reloadDependencies(self: PackManagerContentSource) {.impl: "packmanagercontentsource_reloadDependencies".} =
  var all: seq[PackContentItem]
  for data in self.packData:
    for item in data.items:
      all.add item.get
  for item in all:
    item.dependencies.setLen(0)
    item.dependents.setLen(0)
  for i in 0 ..< all.len:
    let item = all[i]
    for j in i + 1 ..< all.len:
      let other = all[j]
      if PackDependencyManager.packIsDependedUpon(item.manifest, other.manifest):
        other.dependencies.add unowned(item)
        item.dependents.add unowned(other)
    for missing in PackDependencyManager.getMissingDependencyIdentities(item):
      item.report.warnings.add newPackDiscoveryError(PackParseErrorType(0x14),
        @[missing.id.asString(), missing.version.asString()])

proc sortedSelected(items: seq[Unowned[PackContentItem]]): seq[PackContentItem] =
  for item in items:
    if item.state == 1:
      result.add item.get
  stdSort(result, proc (a, b: PackContentItem): bool = a.order < b.order)

proc save(self: PackManagerContentSource) {.impl: "packmanagercontentsource_save".} =
  for data in self.packData:
    let stream = openTextOutput(data.path)
    if stream != nil:
      var list = newJsonArray()
      for item in sortedSelected(data.items):
        var entry = jsonNull()
        ResourceHelper.serializePackStackEntry(item.manifest.getIdentity(), entry)
        list.append(entry)
      writeTextOutput(stream, jsonWriteStyledStream(list))

proc deleteContent(self: PackManagerContentSource, item: ptr ContentItem) {.impl: "packmanagercontentsource_deleteContent".} =
  let location = cast[ptr ManifestContentItem](item).manifest.getLocation()
  let pack = self.repository.getResourcePackInPath(location.getFullPath())
  if pack != nil:
    self.resourcePackManager.removePack(pack)
  self.repository.deletePack(location)
  discard self.repository.removePack(location)

proc repopulateReports(self: PackManagerContentSource, uiDefRepository: var UIDefRepository) {.impl: "packmanagercontentsource_repopulateReports".} =
  var all: seq[Unowned[PackContentItem]]
  for data in self.packData:
    for item in data.items:
      all.add item
  let valid = sortedSelected(all)
  var identities: seq[PackIdVersion]
  for item in valid:
    identities.add item.manifest.getIdentity()
  let stack = newResourcePackStack(identities, self.repository)
  let full = ResourcePackStack()
  self.resourcePackManager.composeFullStack(full, stack, ResourcePackStack(), ResourcePackStack())
  var reports: seq[PackReport]
  var location: ResourceLocation
  location.path = "ui/_ui_defs.json"
  location.fileSystem = ResourceFileSystem(0)
  location.unk8 = ""
  uiDefRepository.validateDefEntries(location, full, reports)
  let stackIdentities = full.getStackAsIdentities()
  for item in valid:
    let identity = item.manifest.getIdentity()
    for k in 0 ..< stackIdentities.len:
      if stackIdentities[k] == identity:
        item.report[] = item.originalReport[]
        item.report.merge(reports[k])
        break

proc destruct(self: PackManagerContentSource) {.impl: "packmanagercontentsource_destruct".} =
  discard
