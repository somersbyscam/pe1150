import api
import game/components/componentstypes
import core/util/jsontext

proc destruct(self: var LevelArchiver) {.impl: "levelarchiver_destruct".} =
  self.entitlementManager = nil
  self.messageCallback = nil

  self.resultPromise = default(StdPromise[LevelArchiverResult])
  self.zipProgress = nil

proc construct(self: var LevelArchiver, filePathManager: ptr FilePathManager, resourcePackRepository: ResourcePackRepository, messageCallback: proc (a0: string) {.closure, raises: [].}) {.impl: "levelarchiver_construct".} =
  self.unk0 = default(array[8, uint8])
  self.zipProgress = newZipUtilsZipProgress()
  construct[LevelArchiverResult](self.resultPromise)
  self.currentState = 0
  self.filePathManager = filePathManager
  self.messageCallback = messageCallback
  self.resourcePackRepository = resourcePackRepository
  self.entitlementManager = nil

proc setEntitlementManager(self: var LevelArchiver, manager: ref EntitlementManager) {.impl: "levelarchiver_setEntitlementManager".} =
  self.entitlementManager = manager

proc setPromise(self: var LevelArchiver, res: LevelArchiverResult) =
  setValue[LevelArchiverResult](self.resultPromise, res)

proc renewPromise(self: var LevelArchiver) =
  var fresh: StdPromise[LevelArchiverResult]
  construct[LevelArchiverResult](fresh)
  self.resultPromise = move(fresh)

proc promiseFuture(self: var LevelArchiver): LevelArchiverFuture =
  getFuture[LevelArchiverResult](self.resultPromise)

proc archiveLevel(self: var LevelArchiver, levelId: string, a1: bool, a2: string, callback: proc (a0: var LevelArchiverResult) {.closure, raises: [].}): LevelArchiverFuture {.impl: "levelarchiver_archiveLevel".} =
  self.renewPromise()
  var res = LevelArchiverResult(code: 1, path: "")
  let levelPath = self.filePathManager[].getWorldsPath() & levelId
  self.zipProgress.clear()
  self.currentState = 2
  self.printStartMessage()
  if not McFile.exists(levelPath):
    res.code = 2
    self.printResultMessage(res)
    self.currentState = 0
    self.setPromise(res)
    return self.promiseFuture()
  var target = a2
  if target.len == 0:
    target = self.filePathManager[].getLevelArchivePath() & levelId & "." & LevelArchiver.EXTENSION_VANILLA
    if not McFile.createFolder(self.filePathManager[].getLevelArchivePath()):
      res.code = 1
      self.printResultMessage(res)
      self.currentState = 0
      self.setPromise(res)
      return self.promiseFuture()

  let this = addr self
  var files: seq[string]
  let filesRef = addr files
  discard McFile.forEachIn(levelPath, true, proc (entry: string, info: pointer) {.closure, raises: [].} =
    if not McFile.isDirectory(cast[ptr McFileStat](info)[]):
      let worlds = this.filePathManager[].getWorldsPath()

      if entry.len >= worlds.len:
        filesRef[].add(entry.substr(worlds.len)))
  let taskFiles = files
  let task = proc (): bool {.closure, raises: [].} =
    var outcome = this[].archiveFiles(target, levelId, a1, taskFiles)
    this[].printResultMessage(outcome)
    if callback != nil:
      callback(outcome)
    this.currentState = 0
    this[].setPromise(outcome)
    this.zipProgress.clear()
    true
  TaskGroup.DISK.queue(task, nil, 1, -1)
  self.promiseFuture()

proc clearArchiveState(self: var LevelArchiver) {.impl: "levelarchiver_clearArchiveState".} =
  self.zipProgress.clear()

proc printStartMessage(self: var LevelArchiver) {.impl: "levelarchiver_printStartMessage".} =
  if self.currentState == 1:
    if self.messageCallback != nil:
      self.messageCallback("level.import.started")
  elif self.currentState == 2:
    if self.messageCallback != nil:
      self.messageCallback("level.export.started")

proc printResultMessage(self: var LevelArchiver, res: LevelArchiverResult) {.impl: "levelarchiver_printResultMessage".} =
  var message = ""
  if res.code == 0:
    if self.currentState == 1:
      message = "level.import.success"
    elif self.currentState == 2:
      message = "level.export.success"
    else:
      return
  elif self.currentState == 1:
    message = "level.import.failed"
  elif self.currentState == 2:
    message = "level.export.failed"
  else:
    return
  if self.messageCallback != nil:
    self.messageCallback(message)

proc archiveLevel(self: var LevelArchiver, level: Level, a1: bool, a2: string, callback: proc (a0: var LevelArchiverResult) {.closure, raises: [].}): LevelArchiverFuture {.impl: "levelarchiver_archiveLevelV2".} =
  self.renewPromise()
  var target = a2
  var res = LevelArchiverResult(code: 1, path: "")
  self.zipProgress.clear()
  self.currentState = 2
  if level.isExporting():

    self.setPromise(res)
    return self.promiseFuture()
  self.printStartMessage()
  if target.len == 0:

    target = self.filePathManager[].getLevelArchivePath() & level.getLevelStorage().getLevelId() & LevelArchiver.EXTENSION_VANILLA
    if not McFile.createFolder(self.filePathManager[].getLevelArchivePath()):
      res.code = 1
      self.printResultMessage(res)
      self.currentState = 0
      self.setPromise(res)
      return self.promiseFuture()
  level.saveDirtyChunks()
  level.saveGameData()
  level.saveBiomeData()
  TaskGroup.DISK.sync_DEPRECATED_ASK_TOMMO()
  var shared: ref LevelArchiverResult
  new(shared)
  shared[] = LevelArchiverResult(code: 1, path: "")

  let this = addr self
  let task = proc (): bool {.closure, raises: [].} =
    level.setIsExporting(true)
    let files = level.getLevelStorage().pauseModificationsAndGetFiles()
    let inner = proc (): bool {.closure, raises: [].} =
      if files.len != 0:
        shared[] = this[].archiveFiles(target, level.getLevelStorage().getLevelId(), a1, files)
      this[].setPromise(shared[])
      true
    let innerDone = proc () {.closure, raises: [].} =
      level.getLevelStorage().resumeModifications()
      level.setIsExporting(false)
      this[].printResultMessage(shared[])
      if callback != nil:
        callback(shared[])
      this.currentState = 0
      this.zipProgress.clear()
    TaskGroup.DISK.queue(inner, innerDone, 1, -1)
    true
  level.taskGroup.queue(task, nil, 1, -1)
  self.promiseFuture()

proc archiveFiles(self: var LevelArchiver, a0: string, a1: string, a2: bool, a3: seq[string]): LevelArchiverResult {.impl: "levelarchiver_archiveFiles".} =
  self.renewPromise()
  discard threadAtomicXchg32(addr self.zipProgress.current, uint32(a3.len))
  result.code = 1
  result.path = ""
  let source = self.filePathManager[].getWorldsPath() & a1
  var status = 0'i32
  if a2:
    let bundle = source & "/mcbundle"
    discard McFile.createFolder(bundle)
    var settings = initZipUtilsZipSettings()
    settings.unk30 = true
    if int32(ZipUtils.zip(source, bundle & "/" & "world." & LevelArchiver.EXTENSION_VANILLA, self.zipProgress, settings)) != 0:
      result.code = 2
      return
    let base = McFile.cleanPath(source)
    var file = base & "/world_behavior_packs.json"
    let behaviorStream = fstreamOpen(file, 0x18)
    let behaviors = ResourcePackStack.deserialize(behaviorStream, self.resourcePackRepository)
    var stopped = false
    for pair in behaviors.stack:
      self.copyPackToTemp(pair.pack, bundle, result)
      if result.code == 2:
        stopped = true
        break
    if not stopped:
      file = base & "/world_resource_packs.json"
      let resourceStream = fstreamOpen(file, 0x18)
      let resources = ResourcePackStack.deserialize(resourceStream, self.resourcePackRepository)
      for pair in resources.stack:
        self.copyPackToTemp(pair.pack, bundle, result)
        if result.code == 2:
          stopped = true
          break
      if not stopped:
        status = int32(ZipUtils.zip(bundle, a0, self.zipProgress, initZipUtilsZipSettings(ZipUtilsZipCompressionLevel(0))))
        discard McFile.deleteDirectory(bundle, true)
      fstreamDestroy(resourceStream)
    fstreamDestroy(behaviorStream)
    if stopped:
      return
  else:
    let base = McFile.cleanPath(source)
    let behaviorFile = base & "/world_behavior_packs.json"
    let resourceFile = base & "/world_resource_packs.json"
    let behaviorsChanged = self.validatePremiumUpgradePacks(behaviorFile)
    let resourcesChanged = self.validatePremiumUpgradePacks(resourceFile)
    var settings = initZipUtilsZipSettings()
    settings.unk30 = true
    status = int32(ZipUtils.zip(source, a0, self.zipProgress, settings))
    if behaviorsChanged:
      self.revertPremiumUpgradePacks(behaviorFile)
    if resourcesChanged:
      self.revertPremiumUpgradePacks(resourceFile)
  if status != 0:
    result.code = 2
  else:
    result.code = 0
    result.path = a0

proc copyPackToTemp(self: var LevelArchiver, pack: ResourcePack, path: string, res: var LevelArchiverResult) {.impl: "levelarchiver_copyPackToTemp".} =
  if int32(pack.getManifest().getPackCategory()) == 2:
    return
  let full = pack.getResourceLocation().getFullPath()
  if pack.isZipped():
    let dest = McFile.getUniqueFilePathForFile(path & "/" & Util.getFileName(full) & ".zip")
    discard McFile.copyFile(full, dest)
  else:
    var settings = initZipUtilsZipSettings()
    settings.unk30 = true
    settings.restrictions.addRestrictedExtensions(ResourcePackRepository.getExpectedFileExtensions())
    let dest = McFile.getUniqueFilePathForFile(path & "/" & pack.getFolderName() & ".zip")
    if ZipUtils.zip(full, dest, self.zipProgress, settings) != 0:
      res.code = 2

proc validatePremiumUpgradePacks(self: var LevelArchiver, path: string): bool {.impl: "levelarchiver_validatePremiumUpgradePacks".} =
  let stream = fstreamOpen(path, 0x18)
  var root = jsonNull()
  var kept = jsonNull()

  var text = ""
  fstreamGetline(stream, uint8('\xff'), text)
  if jsonParse(text, root, true) and root.isArray():
    for entry in root:
      var identity: PackIdVersion
      construct(identity)
      if ResourceHelper.deserializePackStackEntry(entry, identity, PackManifestFactory.MANIFEST_PACK_UUID_UPGRADE_SALT):
        let pack = self.resourcePackRepository.getResourcePackSatisfiesPackId(identity, false)
        if pack == nil:
          kept.append(entry)
        else:
          let manifest = pack.getManifest()
          if int32(manifest.getPackCategory()) != 2:
            kept.append(entry)
          else:
            let current = manifest.getIdentity()
            if identity == current:
              kept.append(entry)
            else:
              var fresh = jsonNull()
              ResourceHelper.serializePackStackEntry(current, fresh)
              kept.append(fresh)
              result = true
  fstreamClose(stream)
  if result:
    let backup = path & ".backup"
    if McFile.exists(backup):
      discard McFile.deleteFile(backup)
    discard McFile.copyFile(path, backup)
    discard McFile.deleteFile(path)
    discard McFile.createFile(path)
    let output = fstreamOpen(path, 0x18)
    fstreamWrite(output, jsonWriteStyledStream(kept, "\t"))
    fstreamClose(output)
    fstreamDestroy(output)
  fstreamDestroy(stream)

proc revertPremiumUpgradePacks(self: var LevelArchiver, path: string) {.impl: "levelarchiver_revertPremiumUpgradePacks".} =
  let backup = path & ".backup"
  if McFile.exists(backup):
    discard McFile.deleteFile(path)
    discard McFile.copyFile(backup, path)
    discard McFile.deleteFile(backup)

proc printMessage(self: var LevelArchiver, message: string) {.impl: "levelarchiver_printMessage".} =
  if self.messageCallback != nil:
    self.messageCallback(message)

proc importLevel(self: var LevelArchiver, path: string, callback: proc (a0: var LevelArchiverResult) {.closure, raises: [].}): LevelArchiverFuture {.impl: "levelarchiver_importLevel".} =
  self.importVanillaLevel(path, callback)

proc importVanillaLevel(self: var LevelArchiver, path: string, callback: proc (a0: var LevelArchiverResult) {.closure, raises: [].}): LevelArchiverFuture {.impl: "levelarchiver_importVanillaLevel".} =
  discard threadAtomicXchg32(addr self.zipProgress.total, 0)
  self.currentState = 1
  self.printStartMessage()
  var res: ref LevelArchiverResult
  new(res)
  res[] = LevelArchiverResult(code: 1, path: "")

  let promise = new(StdPromise[LevelArchiverResult])
  construct[LevelArchiverResult](promise[])

  let this = addr self
  let source = path
  let task = proc (): bool {.closure, raises: [].} =
    if not this[].importWorld(source, res):
      discard this[].importLegacyWorld(source, res)
    true
  let done = proc () {.closure, raises: [].} =
    this[].printResultMessage(res[])
    if callback != nil:
      callback(res[])
    this.currentState = 0
    setValue[LevelArchiverResult](promise[], res[])
  TaskGroup.DISK.queue(task, done, 1, -1)
  getFuture[LevelArchiverResult](promise[])

proc generateFilePickerSettings(self: LevelArchiver, exportType: LevelArchiverExportType, levelId: string): FilePickerSettings {.impl: "levelarchiver_generateFilePickerSettings".} =
  result = initFilePickerSettings()
  if int32(exportType) == 0:
    result.addFileDescription(LevelArchiver.EXTENSION_VANILLA, I18n.get("gui.minecraftWorld"), true)
    result.setPickerTitle(I18n.get("gui.pickWorld"))
  elif int32(exportType) == 1:
    result.addFileDescription(LevelArchiver.EXTENSION_TEMPLATE, I18n.get("gui.worldTemplate"), true)
    result.setPickerTitle(I18n.get("gui.pickWorld"))

proc getOperationPercentage(self: LevelArchiver): float32 {.impl: "levelarchiver_getOperationPercentage".} =
  result = 0
  if self.zipProgress.current != 0:
    result = float32(self.zipProgress.total) / float32(self.zipProgress.current) * 100.0'f32

proc getCurrentState(self: LevelArchiver): int32 {.impl: "levelarchiver_getCurrentState".} =
  self.currentState

proc hasResourcePacks(self: LevelArchiver, path: string): bool {.impl: "levelarchiver_hasResourcePacks".} =
  let base = McFile.cleanPath(self.filePathManager[].getWorldsPath() & path)
  var file = base & "/world_behavior_packs.json"
  let behaviorStream = fstreamOpen(file, 0x18)
  let behaviors = ResourcePackStack.deserialize(behaviorStream, self.resourcePackRepository)
  file = base & "/world_resource_packs.json"
  let resourceStream = fstreamOpen(file, 0x18)
  let resources = ResourcePackStack.deserialize(resourceStream, self.resourcePackRepository)
  result = true
  if behaviors.stack.len == 0:
    result = resources.stack.len != 0
  fstreamDestroy(resourceStream)
  fstreamDestroy(behaviorStream)

proc verifyLevel(self: LevelArchiver, res: ref LevelArchiverResult) {.impl: "levelarchiver_verifyLevel".} =
  discard

proc importWorld(self: var LevelArchiver, path: string, res: ref LevelArchiverResult): bool {.impl: "levelarchiver_importWorld".} =
  if not McFile.exists(path):
    res.code = 2
    return false
  let dest = McFile.createUniquePathFromSeed(self.filePathManager[].getWorldsPath(), proc (seed: int32): string {.closure, raises: [].} =
    Level.createUniqueLevelID(seed))
  discard McFile.createFolder(dest)
  let lockFile = Util.format("%s/%s", [fmtArg(dest), fmtArg(LevelArchiver.IMPORT_LOCK_FILE)])
  if not McFile.createFile(lockFile):
    res.code = 1
    return false
  if ZipUtils.unzip(path, dest, self.zipProgress, initZipUtilsUnzipSettings()) == 0:
    res.code = 0
    res.path = dest
    discard McFile.deleteFile(lockFile)
    return true
  res.code = 3
  discard McFile.deleteDirectory(dest, true)
  false

proc importLegacyWorld(self: var LevelArchiver, path: string, res: ref LevelArchiverResult): bool {.impl: "levelarchiver_importLegacyWorld".} =
  if not McFile.exists(path):
    res.code = 2
    return false
  let dest = McFile.createUniquePathFromSeed(self.filePathManager[].getWorldsPath(), proc (seed: int32): string {.closure, raises: [].} =
    Level.createUniqueLevelID(seed))

  let lockFile = Util.format("%s/%s", [fmtArg(dest), fmtArg(LevelArchiver.IMPORT_LOCK_FILE)])
  if not McFile.createFile(lockFile):
    res.code = 1
    return false
  let zip = unzOpen64(path, nil)
  var entries = 0'u64
  var failed = false
  if zip != nil:
    if unzGetGlobalInfo64(zip, entries) != 0:

      res.code = 3
      discard McFile.deleteDirectory(dest, true)
      return false
    discard threadAtomicXchg32(addr self.zipProgress.current, uint32(entries and 0xffffffff'u64))
    discard McFile.createFolder(dest)
    var buffer = newSeq[uint8](0x20000)
    var index = 0'u64
    while index < entries:
      discard threadAtomicAdd(addr self.zipProgress.total, 1)
      var name = ""
      if unzGetCurrentFileInfo64(zip, name, 0x100'u32) != 0:
        failed = true
        break

      var cut = 0
      var k = name.len
      while true:
        let c = if k < name.len: name[k] else: '\0'
        if c == '/' or c == '\\':
          cut = k
          break
        if k <= 0:
          break
        dec k
      let folder = name.substr(0, cut - 1)
      let target = dest & "/" & name
      discard McFile.createFolder(dest & "/" & folder)
      if unzOpenCurrentFile(zip) != 0:
        discard unzClose(zip)
        res.code = 3
        discard McFile.deleteDirectory(dest, true)
        return false

      let file = stdioFopen(target, "wb")
      while true:
        let count = unzReadCurrentFile(zip, addr buffer[0], 0x20000'u32)
        let written = stdioFwrite(addr buffer[0], 1'u32, cast[uint32](count), file)
        if count <= 0 or cast[uint32](count) != written:
          break
      if unzCloseCurrentFile(zip) != 0:
        discard unzClose(zip)
        res.code = 3
        discard McFile.deleteDirectory(dest, true)
        return false
      if file != nil:
        discard stdioFclose(file)
      inc index
      if index < entries and unzGoToNextFile(zip) != 0:
        failed = true
        break
  if failed:
    discard unzClose(zip)
    res.code = 3
    discard McFile.deleteDirectory(dest, true)
    return false

  if unzClose(zip) != 0:
    res.code = 3
    discard McFile.deleteDirectory(dest, true)
    return false
  res.code = 0
  res.path = dest
  discard McFile.deleteFile(lockFile)
  true
