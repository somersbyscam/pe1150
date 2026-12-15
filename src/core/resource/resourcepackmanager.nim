import std/strutils
import api
import core/resource/coreresourceutil
import game/components/componentstypes
import core/util/jsontext

proc copyPair(pair: PackPair): PackPair =
  let report = newPackReport()
  report[] = pair.report[]
  PackPair(pack: pair.pack, unk4: pair.unk4, report: report)

proc removeFromStack(stack: ResourcePackStack, pack: ResourcePack) =
  var i = 0
  while i < stack.stack.len:
    if stack.stack[i].pack == pack:
      stack.stack.delete(i)
    else:
      inc i

proc construct(self: ResourcePackManager, getPath: proc (): string {.closure, raises: [].}) {.impl: "resourcepackmanager_construct".} =
  self.getPathCallback = getPath
  self.packSourceReport = nil
  self.currentLanguage = ""
  self.unk50 = true
  self.pendingStackChanges = false
  self.fullStack = ResourcePackStack()
  self.stack0 = ResourcePackStack()
  self.stack2 = ResourcePackStack()
  self.stack1 = ResourcePackStack()
  self.stack3 = ResourcePackStack()
  self.stack4 = ResourcePackStack()

proc destruct(self: ResourcePackManager) {.impl: "resourcepackmanager_destruct".} =
  discard

proc load(self: ResourcePackManager, location: ResourceLocation, output: var string): bool {.impl: "resourcepackmanager_load".} =
  for pair in self.fullStack.stack:
    if pair.pack.hasResource(location.path):
      if pair.pack != nil:
        discard pair.pack.getResource(location.path, output)
      break
  output.len != 0

proc getResource(self: ResourcePackManager, path: string, output: var string): bool {.impl: "resourcepackmanager_getResource".} =
  for pair in self.fullStack.stack:
    if pair.pack.hasResource(path):
      if pair.pack != nil:
        return pair.pack.getResource(path, output)
      return false
  false

proc load(self: ResourcePackManager, location: ResourceLocation, output: var string, packs: seq[string]): bool {.impl: "resourcepackmanager_loadV2".} =
  for pair in self.fullStack.stack:
    let pack {.cursor.} = pair.pack
    for sub in packs:
      let path = location.path & sub
      if pack.hasResource(path):
        return pack.getResource(path, output)
  false

proc loadText(self: ResourcePackManager, location: ResourceLocation, output: var string): bool {.impl: "resourcepackmanager_loadText".} =
  result = self.load(location, output)
  Util.normalizeLineEndings(output)

proc loadAllVersionsOf(self: ResourcePackManager, location: ResourceLocation): seq[string] {.impl: "resourcepackmanager_loadAllVersionsOf".} =
  self.fullStack.loadAllVersionsOf(location)

proc loadAllVersionsOf(self: ResourcePackManager, location: ResourceLocation, strategy: ResourcePackMergeStrategy): bool {.impl: "resourcepackmanager_loadAllVersionsOfV2".} =
  self.fullStack.loadAllVersionsOf(location, strategy)

proc loadTexture(self: ResourcePackManager, location: ResourceLocation): MceTextureContainer {.impl: "resourcepackmanager_loadTexture".} =
  var data = ""
  discard self.load(location, data, @[".tga", ".png", ".jpg"])
  AppPlatform.singleton().loadTextureFromStream(data)

proc loadRawTexture(self: ResourcePackManager, location: ResourceLocation): MceTextureContainer {.impl: "resourcepackmanager_loadRawTexture".} =
  var data = ""
  discard self.load(location, data, @[".tga", ".png", ".jpg"])
  initMceTextureContainer(data)

proc isInStreamableLocation(self: ResourcePackManager, location: ResourceLocation): bool {.impl: "resourcepackmanager_isInStreamableLocation".} =
  for pair in self.fullStack.stack:
    if pair.pack.hasResource(location.path):
      if pair.pack != nil:
        return not pair.pack.isZipped()
      return true
  true

proc getPackForResource(self: ResourcePackManager, path: string): ResourcePack {.impl: "resourcepackmanager_getPackForResource".} =
  for pair in self.fullStack.stack:
    if pair.pack.hasResource(path):
      return pair.pack
  nil

proc isInStreamableLocation(self: ResourcePackManager, location: ResourceLocation, packs: seq[string]): bool {.impl: "resourcepackmanager_isInStreamableLocationV2".} =
  for pair in self.fullStack.stack:
    let pack {.cursor.} = pair.pack
    for sub in packs:
      if pack.hasResource(location.path & sub):
        return not pack.isZipped()
  true

proc getPath(self: ResourcePackManager, location: ResourceLocation): string {.impl: "resourcepackmanager_getPath".} =
  for pair in self.fullStack.stack:
    if pair.pack.hasResource(location.path):
      if pair.pack != nil:
        return pair.pack.getResourceLocation().getFullPath() & "/" & location.path
      return ""
  ""

proc getPath(self: ResourcePackManager, location: ResourceLocation, packs: seq[string]): string {.impl: "resourcepackmanager_getPathV2".} =
  for pair in self.fullStack.stack:
    let pack {.cursor.} = pair.pack
    for sub in packs:
      let path = location.path & sub
      if pack.hasResource(path):
        return pack.getResourceLocation().getFullPath() & "/" & path
  ""

proc getPathContainingResource(self: ResourcePackManager, location: ResourceLocation): string {.impl: "resourcepackmanager_getPathContainingResource".} =
  for pair in self.fullStack.stack:
    if pair.pack.hasResource(location.path):
      if pair.pack != nil:
        return pair.pack.getResourceLocation().getFullPath() & "/"
      return ""
  ""

proc getPathContainingResource(self: ResourcePackManager, location: ResourceLocation, packs: seq[string]): string {.impl: "resourcepackmanager_getPathContainingResourceV2".} =
  for pair in self.fullStack.stack:
    let pack {.cursor.} = pair.pack
    for sub in packs:
      if pack.hasResource(location.path & sub):
        return pack.getResourceLocation().getFullPath()
  ""

proc getStackSize(self: ResourcePackManager): int32 {.impl: "resourcepackmanager_getStackSize".} =
  int32(self.fullStack.stack.len)

proc isTextureFile(path: string): int =
  let dot = path.find('.')
  if dot != -1 and path.len - dot == 4:
    let extension = path.substr(dot + 1)
    if extension == "tga" or extension == "png" or extension == "jpg":
      return dot
  -1

proc collectTextures(found: var HashMap[ResourceLocation, PackIdVersion], pack: ResourcePack) =
  let id = pack.getPackId()
  let version = pack.getVersion()
  var content = ""
  if not pack.getResource(ResourcePack.TEXTURES_LIST_PATH, content):
    discard pack.getResourceLocation()
    var listed: seq[string]
    pack.forEachIn("textures/", proc (path: string) {.closure, raises: [].} =
      listed.add(path), false)
    for path in listed:
      let dot = isTextureFile(path)
      if dot != -1:
        let location = ResourceLocation(path: path.substr(0, dot - 1), fileSystem: ResourceFileSystem(0), unk8: "")
        found.emplace(location, initPackIdVersion(id, version))
  else:
    var root = jsonNull()
    if jsonParse(content, root, true):
      for entry in root:
        if entry.isString:
          let location = ResourceLocation(path: entry.asString(""), fileSystem: ResourceFileSystem(0), unk8: "")
          found.emplace(location, initPackIdVersion(id, version))

proc findAllTexturesInUse(self: ResourcePackManager): seq[ResourceLocationPair] {.impl: "resourcepackmanager_findAllTexturesInUse".} =
  var found = initHashMap[ResourceLocation, PackIdVersion]()
  for pair in self.fullStack.stack:
    collectTextures(found, pair.pack)
  for location, identity in found.pairs:
    result.add initResourceLocationPair(location, identity)

proc setStack(self: ResourcePackManager, stack: ResourcePackStack, stackType: ResourcePackStackType, composeNow: bool) {.impl: "resourcepackmanager_setStack".} =
  let current =
    case int32(stackType)
    of 0: self.stack0
    of 1: self.stack1
    of 2: self.stack2
    of 3: self.stack3
    of 4: self.stack4
    else: nil
  if int32(stackType) < 0 or int32(stackType) > 4:
    discard
  else:
    if not composeNow:
      if stack.stack.len == current.stack.len:
        var same = true
        for i in 0 ..< stack.stack.len:
          if stack.stack[i].pack != current.stack[i].pack:
            same = false
            break
        if same:
          return
    case int32(stackType)
    of 0: self.stack0 = stack
    of 1: self.stack1 = stack
    of 2: self.stack2 = stack
    of 3: self.stack3 = stack
    else: self.stack4 = stack
  self.handleComposeStack(composeNow)

proc handleComposeStack(self: ResourcePackManager, composeNow: bool) {.impl: "resourcepackmanager_handleComposeStack".} =
  if composeNow:
    if self.shouldRebuildStack():
      self.composeFullStack(self.fullStack, self.stack3, self.stack1, self.stack2)
    self.updateLanguageSubpacks()
    if not self.unk50:
      self.notifyActiveResourcePackChanged()
    self.unk50 = false
    self.pendingStackChanges = false
  else:
    self.pendingStackChanges = true

proc clearStack(self: ResourcePackManager, stackType: ResourcePackStackType, composeNow: bool) {.impl: "resourcepackmanager_clearStack".} =
  case int32(stackType)
  of 0: self.stack0.stack.setLen(0)
  of 1: self.stack1.stack.setLen(0)
  of 2: self.stack2.stack.setLen(0)
  of 3: self.stack3.stack.setLen(0)
  of 4: self.stack4.stack.setLen(0)
  else: discard
  self.handleComposeStack(composeNow)

proc clearPackReports(self: ResourcePackManager) {.impl: "resourcepackmanager_clearPackReports".} =
  self.fullStack.clearPackReports()

proc mergePackReports(self: ResourcePackManager, reports: var seq[PackReport]) {.impl: "resourcepackmanager_mergePackReports".} =
  self.fullStack.mergePackReports(reports)

proc getStack(self: ResourcePackManager, stackType: ResourcePackStackType): ResourcePackStack {.impl: "resourcepackmanager_getStack".} =
  case int32(stackType)
  of 0: self.stack0
  of 1: self.stack1
  of 2: self.stack2
  of 3: self.stack3
  else: self.stack4

proc shouldRebuildStack(self: ResourcePackManager): bool {.impl: "resourcepackmanager_shouldRebuildStack".} =
  var combined: seq[ResourcePack]
  for stack in [self.stack0, self.stack2, self.stack1, self.stack3, self.stack4]:
    for pair in stack.stack:
      combined.add pair.pack
  if combined.len != self.fullStack.stack.len:
    return true
  for i in 0 ..< combined.len:
    if self.fullStack.stack[i].pack != combined[i]:
      return true
  false

proc composeFullStack(self: ResourcePackManager) {.impl: "resourcepackmanager_composeFullStack".} =
  if self.shouldRebuildStack():
    self.composeFullStack(self.fullStack, self.stack3, self.stack1, self.stack2)
  self.updateLanguageSubpacks()
  if not self.unk50:
    self.notifyActiveResourcePackChanged()
  self.unk50 = false
  self.pendingStackChanges = false

proc composeFullStack(self: ResourcePackManager, output: ResourcePackStack, a1: ResourcePackStack, a2: ResourcePackStack, a3: ResourcePackStack) {.impl: "resourcepackmanager_composeFullStackV2".} =
  output.stack.setLen(0)
  for pair in self.stack0.stack:
    output.stack.add copyPair(pair)
  for pair in a3.stack:
    output.stack.add copyPair(pair)
  for pair in a2.stack:
    output.stack.add copyPair(pair)
  for pair in a1.stack:
    output.stack.add copyPair(pair)
  for pair in self.stack4.stack:
    output.stack.add copyPair(pair)
  output.removeDuplicates()

proc updateLanguageSubpacks(self: ResourcePackManager) {.impl: "resourcepackmanager_updateLanguageSubpacks".} =
  let language = I18n.getCurrentLanguage()
  if language != nil:
    for pair in self.fullStack.stack:
      pair.pack.setLocale(language.getFullLanguageCode())
  self.notifyLanguageSubpacksChanged()

proc notifyActiveResourcePackChanged(self: ResourcePackManager) {.impl: "resourcepackmanager_notifyActiveResourcePackChanged".} =
  for i in countdown(self.listeners.len - 1, 0):
    self.listeners[i].onActiveResourcePacksChanged(self)

proc getGlobalStackFromFullStack(self: ResourcePackManager, output: ResourcePackStack) {.impl: "resourcepackmanager_getGlobalStackFromFullStack".} =
  if self.stack3.stack.len != 0:
    let first = self.stack3.stack[0].pack
    var i = 0
    while i < self.fullStack.stack.len and self.fullStack.stack[i].pack != first:
      inc i
    while i < self.fullStack.stack.len:
      output.stack.add copyPair(self.fullStack.stack[i])
      inc i

proc registerResourcePackListener(self: ResourcePackManager, listener: ResourcePackListener) {.impl: "resourcepackmanager_registerResourcePackListener".} =
  if listener notin self.listeners:
    self.listeners.add listener

proc unRegisterResourcePackListener(self: ResourcePackManager, listener: ResourcePackListener) {.impl: "resourcepackmanager_unRegisterResourcePackListener".} =
  let i = self.listeners.find(listener)
  if i >= 0:
    self.listeners.delete(i)

proc notifyLanguageSubpacksChanged(self: ResourcePackManager) {.impl: "resourcepackmanager_notifyLanguageSubpacksChanged".} =
  for i in countdown(self.listeners.len - 1, 0):
    self.listeners[i].onLanguageSubpacksChanged()

proc getResourcesOfGroup(self: ResourcePackManager, pack: ResourcePack, group: string): seq[string] {.impl: "resourcepackmanager_getResourcesOfGroup".} =
  var found: seq[string]
  let collect = proc (path: string) {.closure, raises: [].} =
    found.add path
  pack.forEachIn(group, collect, false)
  found

proc checkHasExtraLocaleResources(self: ResourcePackManager, locale: string): bool {.impl: "resourcepackmanager_checkHasExtraLocaleResources".} =
  if locale.len == 0:
    return false
  for pair in self.fullStack.stack:
    if pair.pack.hasExtraResourcesForLocale(locale):
      return true
  false

proc onLanguageChanged(self: ResourcePackManager) {.impl: "resourcepackmanager_onLanguageChanged".} =
  let code = I18n.getCurrentLanguage().getFullLanguageCode()
  if code != self.currentLanguage:
    let hadExtra = self.checkHasExtraLocaleResources(self.currentLanguage)
    let hasExtra = self.checkHasExtraLocaleResources(code)
    self.currentLanguage = code
    if hadExtra != hasExtra:
      self.updateLanguageSubpacks()

proc onVanillaPackDownloadComplete(self: ResourcePackManager) {.impl: "resourcepackmanager_onVanillaPackDownloadComplete".} =
  for i in countdown(self.listeners.len - 1, 0):
    self.listeners[i].onVanillaPackDownloadComplete()

proc handlePendingStackChanges(self: ResourcePackManager) {.impl: "resourcepackmanager_handlePendingStackChanges".} =
  if self.pendingStackChanges:
    if self.shouldRebuildStack():
      self.composeFullStack(self.fullStack, self.stack3, self.stack1, self.stack2)
    self.updateLanguageSubpacks()
    if not self.unk50:
      self.notifyActiveResourcePackChanged()
    self.unk50 = false
    self.pendingStackChanges = false

proc copyPacksToNewLevel(self: ResourcePackManager, levelPath: string, packType: PackType) {.impl: "resourcepackmanager_copyPacksToNewLevel".} =
  var target = levelPath & "/"
  target.add(if int8(packType) == 1: "resource_packs/" else: "behavior_packs/")
  discard McFile.createFolder(target)
  let combined = ResourcePackStack()
  for source in [self.stack2, self.stack1]:
    if source != nil:
      for pair in source.stack:
        combined.stack.add copyPair(pair)
  combined.removeDuplicates()
  for pack in combined.getStack():
    if int32(pack.category) == 1 or int32(pack.category) == 2:
      continue
    let fullPath = pack.getResourceLocation().getFullPath()
    if not pack.isZipped():
      let unique = McFile.getUniqueFilePathForDirectory(target & pack.getFolderName())
      discard McFile.copyDirectory(fullPath, unique)
    else:
      let unique = McFile.getUniqueFilePathForFile(target & Util.getFileName(fullPath) & ".zip")
      discard McFile.copyFile(fullPath, unique)

proc getPackSourceReport(self: ResourcePackManager): ref PackSourceReport {.impl: "resourcepackmanager_getPackSourceReport".} =
  self.packSourceReport

proc setPackSourceReport(self: ResourcePackManager, report: PackSourceReport) {.impl: "resourcepackmanager_setPackSourceReport".} =
  self.packSourceReport = cloneSourceReport(report)

proc removePack(self: ResourcePackManager, pack: ResourcePack) {.impl: "resourcepackmanager_removePack".} =
  for stack in [self.stack0, self.stack2, self.stack1, self.stack3, self.stack4]:
    removeFromStack(stack, pack)
  if self.shouldRebuildStack():
    self.composeFullStack(self.fullStack, self.stack3, self.stack1, self.stack2)
  self.updateLanguageSubpacks()
  if not self.unk50:
    self.notifyActiveResourcePackChanged()
  self.unk50 = false
  self.pendingStackChanges = false
