import api

proc getTemplateFolder(T: typedesc[ExternalContentManager]): string {.impl: "externalcontentmanager_getTemplateFolder".} =
  AppPlatform.singleton().getUserdataPathForLevels() & ExternalContentManager.TEMPLATE_PATH

proc construct(self: var ExternalContentManager, levelLoader: var LevelLoader, repository: ResourcePackRepository, factory: var PackManifestFactory, skinRepository: SkinRepository) {.impl: "externalcontentmanager_construct".} =
  self.levelLoader = addr levelLoader
  self.repository = repository
  self.manifestFactory = addr factory
  self.skinRepository = skinRepository
  self.packSource = nil
  self.loadingContent = initHashSetStd[ExternalContentManagerLoadingContentData](10)
  self.tempPath = Util.format("%s/TempImportPacks/", [fmtArg(AppPlatform.singleton().getTempPath())])
  discard McFile.deleteDirectory(self.tempPath, true)
  discard McFile.createFolder(self.tempPath)
  var noKeys: HashMap[string, string]
  var sources: seq[PackSource]
  sources.add newDirectoryPackSource(AppPlatform.singleton().getUserdataPathForLevels() & ExternalContentManager.TEMPLATE_PATH, PackType(3), PackOrigin(3), noKeys)
  sources.add newInPackagePackSource(PackType(3))
  self.packSource = newCompositePackSource(sources)

proc destruct(self: var ExternalContentManager) {.impl: "externalcontentmanager_destruct".} =
  discard McFile.deleteDirectory(self.tempPath, true)
  self.loadingContent.clear()
  self.packSource = nil

proc packExists(self: ExternalContentManager, manifest: PackManifest): bool {.impl: "externalcontentmanager_packExists".} =
  let packType = int8(manifest.getPackType())
  if packType == 1 or packType == 2:
    let pack = self.repository.getResourcePackForPackId(manifest.getIdentity())
    if pack != nil and not pack.getManifest().isPremium():
      return true
    false
  elif packType == 3:

    discard self.packSource.load(self.manifestFactory[], self.repository.entitlementManager)
    self.packSource.fetchPack(manifest.getIdentity()) != nil
  else:
    false

proc considerForZipHierarchyImport(self: ExternalContentManager, manifest: PackManifest, report: PackReport): bool {.impl: "externalcontentmanager_considerForZipHierarchyImport".} =
  let errors = report.getErrors()
  if errors.len == 1:
    if int32(errors[0].packErrorType) == 2 and errors[0].getErrorValue() == 4:
      return int8(manifest.getManifestOrigin()) == 1
  false

proc importContent(self: var ExternalContentManager, context: ImportContext, path: string, a2: bool, a3: bool) {.impl: "externalcontentmanager_importContent".} =
  let extension = Util.toLower(Util.getExtension(path))
  if extension == "mcaddon":
    self.importMCAddon(context, path)
    return
  if extension == "mcworld":
    self.importMCWorld(context, path, a2, a3)
    return
  let this = addr self
  let manifest = newPackManifest(ManifestType(0))
  let report = newPackReport()
  let location = ResourceLocation(path: path, fileSystem: ResourceFileSystem(2), unk8: "")
  let work = proc (): bool {.closure, raises: [].} =

    var noKeys: HashMap[string, string]
    discard manifest.assign(this.manifestFactory[].create(location, this.repository.entitlementManager, report, noKeys))
    true
  let finish = proc () {.closure, raises: [].} =

    if report.hasErrors(PackErrorType(3)):
      context.notifyImportFailed(ImportFailure(2), manifest, report, path)
      return
    if report.hasErrors():

      var proceed = false
      if this[].considerForZipHierarchyImport(manifest, report):
        var done: ref bool
        new(done)
        done[] = false
        var settings = initZipUtilsUnzipSettings()
        settings.fileInterface = AppPlatform.singleton().getFileInterface(location.fileSystem)
        var names: seq[string]
        var bad = not ZipUtils.getFilenames(path, names, initZipUtilsUnzipSettings(settings))
        var rootName = ""
        for name in names:
          if Util.split(name, '/').len == 1:
            if rootName.len != 0:
              bad = true
              break
            rootName = name
        proceed = rootName.len != 0 and not bad
        if proceed:
          let destination = McFile.getUniqueFilePathForDirectory(this.tempPath & Util.getFileName(path))
          discard McFile.createFolder(destination)
          let unzip = proc (): bool {.closure, raises: [].} =

            let progress = context.progress.createProgress()
            if ZipUtils.unzip(path, destination, progress, initZipUtilsUnzipSettings(settings)) != 0:
              discard McFile.deleteDirectory(destination, true)
            else:
              done[] = true
            true
          let unzipped = proc () {.closure, raises: [].} =

            if not done[]:
              context.notifyImportFailed(ImportFailure(2), manifest, report, path)
              return
            this[].importContent(context, destination & "/" & rootName, true, a3)
          TaskGroup.DISK.queue(unzip, unzipped, 1, -1)
      if not proceed:
        context.notifyImportFailed(ImportFailure(4), manifest, report, path)
      return
    context.notifyImportStarted(manifest)
    if this[].packExists(manifest):
      context.notifyImportFailed(ImportFailure(1), manifest, report, path)
      return
    let packType = int8(manifest.getPackType())
    if packType == 1 or packType == 2 or packType == 3 or packType == 5:
      this[].importMCPack(context, location, manifest, report, a2)
    else:
      context.notifyImportFailed(ImportFailure(4), manifest, report, path)
  TaskGroup.DISK.queue(work, finish, 1, -1)

proc importMCAddon(self: var ExternalContentManager, context: ImportContext, path: string) {.impl: "externalcontentmanager_importMCAddon".} =
  let progress = newZipUtilsZipProgress()
  let settings = initZipUtilsUnzipSettings()
  let directory = McFile.getUniqueFilePathForDirectory(Util.format("%s/addon/", [fmtArg(self.tempPath)]))
  discard McFile.createFolder(directory)
  if ZipUtils.unzip(path, directory, progress, initZipUtilsUnzipSettings(settings)) == 0:
    context.notifyMultiImportStarted(directory)
    let this = addr self
    discard McFile.forEachIn(directory, false, proc (entry: string, a1: pointer) {.closure, raises: [].} =

      this[].importContent(context, entry, true, false))

proc importMCWorld(self: var ExternalContentManager, context: ImportContext, path: string, a2: bool, a3: bool) {.impl: "externalcontentmanager_importMCWorld".} =
  self.levelLoader[].queueLevelForImport(context, path, a3, a2)

proc getLoadingPacks(self: ExternalContentManager, packType: PackType): seq[ResourceLocation] {.impl: "externalcontentmanager_getLoadingPacks".} =
  for entry in self.loadingContent:
    if int8(entry.packType) == int8(packType):
      result.add entry.location

proc importMCPack(self: var ExternalContentManager, context: ImportContext, location: ResourceLocation, manifest: PackManifest, report: PackReport, a4: bool) {.impl: "externalcontentmanager_importMCPack".} =
  var root: string
  case int8(manifest.getPackType())
  of 1: root = context.getResourcePacksPath()
  of 2: root = context.getBehaviorPacksPath()
  of 3: root = context.getWorldTemplatePath()
  of 5: root = self.skinRepository.getSkinPacksPath()
  else: return

  discard manifest.getName()
  let destination = McFile.getUniqueFilePathForDirectory(root & "/" & context.generatePackFolderName(manifest))
  let isZip = int8(manifest.getManifestOrigin()) == 1
  let unzip = context.shouldUnzipToDestination(manifest)
  let source = manifest.getLocation().getFullPath()
  let loading = ExternalContentManagerLoadingContentData(packType: manifest.getPackType(), location: location)
  if self.loadingContent.contains(loading):
    return
  self.loadingContent.incl loading
  if not McFile.folderExists(root):
    discard McFile.createFolder(root)
  if McFile.folderExists(destination):
    discard McFile.deleteDirectory(destination, true)
  let this = addr self
  let packType = int8(manifest.getPackType())
  let hadWarnings = report.hasWarnings()
  let copied = proc (ok: bool) {.closure, raises: [].} =

    let imported = newPackReport()
    var noKeys: HashMap[string, string]
    let created = this.manifestFactory[].create(ResourceLocation(path: destination, fileSystem: ResourceFileSystem(2), unk8: ""), this.repository.entitlementManager, imported, noKeys)
    var success = ok
    if ok:
      if packType == 1 or packType == 2:
        this.repository.addKnownPackFromImport(created)
        this.repository.refreshPacks()
        success = this.repository.getResourcePackInPath(destination) != nil
      elif packType == 5:
        success = this.skinRepository.importSkinPack(created, true)
    if success:
      context.notifyImportSucceeded(ImportSuccess(if hadWarnings: 1 else: 0), created, imported, destination)
    else:

      context.notifyImportFailed(ImportFailure(4), nil, imported, destination)
    if a4:
      if isZip:
        discard McFile.deleteFile(source)
      else:
        discard McFile.deleteDirectory(source, true)
    this.loadingContent.excl loading
  PackMover.copyPack(manifest, destination, not unzip, context.progress, copied)
