import api

proc destruct(self: var ContentManager) {.impl: "contentmanager_destruct".} =
  discard

proc construct(self: var ContentManager, screenModel: MinecraftScreenModel, storeCatalog: var StoreCatalogRepository, contentCatalog: var ContentCatalogService) {.impl: "contentmanager_construct".} =
  self.screenModel = screenModel
  self.storeCatalogRepository = addr storeCatalog
  self.contentCatalogService = addr contentCatalog
  self.contentItems = @[]
  self.sources = @[]
  self.views = @[]
  self.nextContentId = 1
  self.worldResourcePacksFile = "/world_resource_packs.json"
  self.worldBehaviorPacksFile = "/world_behavior_packs.json"

proc register(self: var ContentManager, source: ContentSource): ContentSource =
  source.load()
  self.generateItems(source)
  for view in self.views:
    view.reload()
  self.sources.add source
  source

proc newPackSource(self: var ContentManager): PackManagerContentSource =
  result = PackManagerContentSource()
  result.sourceType = 1
  result.resourcePackManager = self.screenModel.getResourcePackManager()
  result.repository = self.screenModel.getResourcePackRepository()
  result.manifestFactory = self.screenModel.getPackManifestFactory()
  result.entitlementManager = self.screenModel.getEntitlementManager()
  result.storeCatalogRepository = self.storeCatalogRepository

proc loadContent(self: var ContentManager, contentType: ContentType, flags: ContentFlags): ContentSource {.impl: "contentmanager_loadContent".} =
  case int32(contentType)
  of 1:
    for source in self.sources:
      if source.sourceType == 4:
        return source
    let source = WorldContentSource()
    source.sourceType = 4
    source.levelSource = self.screenModel.getLevelSource()
    self.register(source)
  of 2:
    for source in self.sources:
      if source.sourceType == 5:
        return source
    let source = WorldTemplateSource()
    source.sourceType = 5
    source.worldTemplateManager = self.screenModel.getWorldTemplateManager()
    self.register(source)
  of 3:
    self.loadResourceContent(ContentType(3), flags)
  of 4:
    self.loadResourceContent(ContentType(4), flags)
  else:
    nil

proc loadResourceContent(self: var ContentManager, contentType: ContentType, flags: ContentFlags): ContentSource {.impl: "contentmanager_loadResourceContent".} =
  for source in self.sources:
    if source.sourceType == 1:
      let packs = PackManagerContentSource(source)
      if int32(packs.contentType) == int32(contentType) and int32(packs.flags) == int32(flags):
        return source
  let packType = PackType(if int32(contentType) == 3: 1'i8 else: 2'i8)
  let source = self.newPackSource()
  var noKeys: HashMap[string, string]
  var sources: seq[PackSource]
  let data = PackManagerContentSourcePackData()
  if (int32(flags) and 1) == 0:
    sources.add newInPackagePackSource(packType)
    let path =
      if int32(contentType) == 3: source.repository.getResourcePacksPath()
      else: source.repository.getBehaviorPacksPath()
    sources.add newDirectoryPackSource(path, packType, PackOrigin(3), noKeys)
    sources.add newDirectoryPackSource(ResourcePackRepository.getPremiumPackPath(), packType, PackOrigin(5), noKeys)

    data.path = self.screenModel.getGlobalResourcePacksPath()
    data.contentType = contentType
    data.source = newCompositePackSource(sources)
    source.packData.add data
    source.contentType = contentType
    source.flags = ContentFlags(0x10)
  else:
    sources.add newDirectoryPackSource(source.repository.getCachedResourcePacksPath(), packType, PackOrigin(4), noKeys)
    data.path = self.screenModel.getGlobalResourcePacksPath()
    data.contentType = ContentType(3)
    data.source = newCompositePackSource(sources)
    source.packData.add data
    source.contentType = contentType
    source.flags = ContentFlags(1)
  self.register(source)

proc addContentSource(self: var ContentManager, source: ContentSource): ContentSource {.impl: "contentmanager_addContentSource".} =
  source.load()
  self.generateItems(source)
  for view in self.views:
    view.reload()
  self.sources.add source
  source

proc sameFilters(a, b: seq[PackType]): bool =
  if a.len != b.len:
    return false
  for i in 0 ..< a.len:
    if int8(a[i]) != int8(b[i]):
      return false
  true

proc loadContent(self: var ContentManager, filter: InvalidPacksFilterGroup): ContentSource {.impl: "contentmanager_loadContentV2".} =
  for source in self.sources:
    if source.sourceType == 3 and sameFilters(InvalidResourceSource(source).filterGroup.filters, filter.filters):
      return source
  let source = InvalidResourceSource()
  source.sourceType = 3
  construct(source.filterGroup)
  source.repository = self.screenModel.getResourcePackRepository()
  source.filterGroup.filters = filter.filters
  self.register(source)

proc loadContent(self: var ContentManager, level: LevelSummary): ContentSource {.impl: "contentmanager_loadContentV3".} =
  for source in self.sources:

    if source.sourceType == 1 and int32(PackManagerContentSource(source).flags) == 8:
      return source
  let resourceFolder = self.getWorldResourceFolder(level.id)
  let behaviorFolder = self.getWorldBehaviorFolder(level.id)
  let resourcePath = self.getWorldResourcePath(level.id)
  let behaviorPath = self.getWorldBehaviorPath(level.id)
  let source = self.newPackSource()
  source.flags = ContentFlags(0x18)
  var noKeys: HashMap[string, string]
  var resources: seq[PackSource]
  resources.add newInPackagePackSource(PackType(1))
  resources.add newDirectoryPackSource(resourceFolder, PackType(1), PackOrigin(2), noKeys)
  resources.add newDirectoryPackSource(source.repository.getResourcePacksPath(), PackType(1), PackOrigin(3), noKeys)
  resources.add newDirectoryPackSource(ResourcePackRepository.getPremiumPackPath(), PackType(1), PackOrigin(5), noKeys)

  let resourceData = PackManagerContentSourcePackData()
  resourceData.path = resourcePath
  resourceData.contentType = ContentType(3)
  resourceData.source = newCompositePackSource(resources)
  source.packData.add resourceData
  var behaviors: seq[PackSource]
  behaviors.add newInPackagePackSource(PackType(2))
  behaviors.add newDirectoryPackSource(behaviorFolder, PackType(2), PackOrigin(2), noKeys)
  behaviors.add newDirectoryPackSource(source.repository.getBehaviorPacksPath(), PackType(2), PackOrigin(3), noKeys)
  behaviors.add newDirectoryPackSource(ResourcePackRepository.getPremiumPackPath(), PackType(2), PackOrigin(5), noKeys)
  let behaviorData = PackManagerContentSourcePackData()
  behaviorData.path = behaviorPath
  behaviorData.contentType = ContentType(4)
  behaviorData.source = newCompositePackSource(behaviors)
  source.packData.add behaviorData
  self.register(source)

proc worldPath(self: ContentManager, levelId: string, tail: string): string =
  var path = McFile.cleanPath(self.screenModel.getLevelBasePath())
  path.add "/"
  path.add levelId
  path.add "/"
  path.add tail
  McFile.cleanPath(path)

proc getWorldResourceFolder(self: var ContentManager, levelId: string): string {.impl: "contentmanager_getWorldResourceFolder".} =
  self.worldPath(levelId, ResourcePackRepository.RESOURCE_PACKS_PATH)

proc getWorldBehaviorFolder(self: var ContentManager, levelId: string): string {.impl: "contentmanager_getWorldBehaviorFolder".} =
  self.worldPath(levelId, ResourcePackRepository.BEHAVIOR_PACK_PATH)

proc getWorldResourcePath(self: var ContentManager, levelId: string): string {.impl: "contentmanager_getWorldResourcePath".} =
  self.worldPath(levelId, self.worldResourcePacksFile)

proc getWorldBehaviorPath(self: var ContentManager, levelId: string): string {.impl: "contentmanager_getWorldBehaviorPath".} =
  self.worldPath(levelId, self.worldBehaviorPacksFile)

proc getContentView(self: var ContentManager, filter: proc (a0: ptr ContentItem): bool {.closure, raises: [].}): ContentView {.impl: "contentmanager_getContentView".} =
  for item in self.contentItems:
    discard filter(cast[ptr ContentItem](item))
  let view = newContentView(self)
  view.filter = filter
  view.reload()
  self.views.add view
  view

proc getSources(self: ContentManager): seq[ContentSource] {.impl: "contentmanager_getSources".} =
  self.sources

proc getContentItems(self: ContentManager): seq[ref ContentItem] {.impl: "contentmanager_getContentItems".} =
  self.contentItems

proc generateItems(self: var ContentManager, source: ContentSource) {.impl: "contentmanager_generateItems".} =
  var kept: seq[ref ContentItem]
  for item in self.contentItems:
    var owned = false
    for i in 0 ..< source.items.len:
      let known = source.items[i]
      if known != nil and known.contentId == item.contentId:
        source.items[i] = nil
        owned = true
        break
    if not owned:
      kept.add item
  self.contentItems = kept
  source.items.setLen(0)
  for item in source.generateItems():
    source.items.add cast[ptr ContentItem](item)
    self.addContentItem(item)

proc addContentItem(self: var ContentManager, item: ref ContentItem) {.impl: "contentmanager_addContentItem".} =
  item.contentId = self.nextContentId
  inc self.nextContentId
  self.contentItems.add item

proc reloadSources(self: var ContentManager) {.impl: "contentmanager_reloadSources".} =
  for source in self.sources:
    source.save()
    source.load()
  for source in self.sources:
    self.generateItems(source)
  for view in self.views:
    view.reload()

proc reloadItems(self: var ContentManager) {.impl: "contentmanager_reloadItems".} =
  for source in self.sources:
    self.generateItems(source)
  for view in self.views:
    view.reload()

proc reloadViews(self: var ContentManager) {.impl: "contentmanager_reloadViews".} =
  for view in self.views:
    view.reload()

proc isPack(item: ref ContentItem): bool =
  int32(item.contentType) == 3 or int32(item.contentType) == 4

proc populateDependencies(self: ContentManager) {.impl: "contentmanager_populateDependencies".} =
  for item in self.contentItems:
    if item.isPack:
      PackContentItem(item).dependencies.setLen(0)
      PackContentItem(item).dependents.setLen(0)
  for item in self.contentItems:
    if not item.isPack:
      continue
    let pack = PackContentItem(item)
    if pack.manifest == nil or (int32(pack.flags) and 1) != 0:
      continue
    for candidate in self.contentItems:
      if not candidate.isPack:
        continue
      let other = PackContentItem(candidate)
      if other.manifest != nil and PackDependencyManager.packIsDependedUpon(pack.manifest, other.manifest):
        other.dependencies.add unowned(pack)
        pack.dependents.add unowned(other)

proc deleteContent(self: var ContentManager, item: ptr ContentItem) {.impl: "contentmanager_deleteContent".} =
  self.deleteContent(@[item])

proc deleteContent(self: var ContentManager, items: seq[ptr ContentItem]) {.impl: "contentmanager_deleteContentV2".} =
  var doomed: seq[ptr ContentItem]
  for item in items:
    if item == nil:
      continue
    if int32(item.contentType) == 6:

      block search:
        for view in self.views:
          for collection in view.collections:
            if collection.item.contentId == item.contentId:
              for member in collection.items:
                doomed.add member
              collection.items.setLen(0)
              break search
    else:
      doomed.add item
  for item in doomed:
    if item.source != nil:
      item.source.deleteContent(item)
  for source in self.sources:
    source.save()
    source.load()
  for source in self.sources:
    self.generateItems(source)
  for view in self.views:
    view.reload()

proc deleteContent2(self: var ContentManager, items: seq[ptr ContentItem]) {.impl: "contentmanager_deleteContent2".} =
  self.deleteContent(items)

proc generateContentId(self: var ContentManager): uint64 {.impl: "contentmanager_generateContentId".} =
  result = self.nextContentId
  inc self.nextContentId
