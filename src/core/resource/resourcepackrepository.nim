import api
import core/resource/coreresourceutil
import game/components/componentstypes
import core/util/jsontext

proc construct(self: ResourcePackRepository, eventing: MinecraftEventing, factory: var PackManifestFactory, entitlements: ptr EntitlementManager, filePathManager: ptr FilePathManager) {.impl: "resourcepackrepository_construct".} =
  self.filePathManager = filePathManager
  self.eventing = eventing
  self.manifestFactory = addr factory
  self.entitlementManager = entitlements
  self.worldPath = ""
  self.cachedPacksAdded = false
  self.generatePackSource()
  self.loadPacks()
  self.findVanillaPacks()
  discard McFile.createFolder(self.getResourcePacksPath())
  discard McFile.createFolder(self.getBehaviorPacksPath())
  discard McFile.createFolder(self.getSkinPacksPath())
  discard McFile.createFolder(self.getTemplatePacksPath())

proc generatePackSource(self: ResourcePackRepository) {.impl: "resourcepackrepository_generatePackSource".} =
  self.packSource = nil
  self.packLoadingReport = nil
  var noKeys: HashMap[string, string]
  var sources: seq[PackSource]
  if self.worldPath.len != 0:
    var world: seq[PackSource]

    world.add newDirectoryPackSource(self.worldPath & "\\" & ResourcePackRepository.RESOURCE_PACKS_PATH, PackType(1), PackOrigin(2), noKeys)
    world.add newDirectoryPackSource(self.worldPath & "\\" & ResourcePackRepository.BEHAVIOR_PACK_PATH, PackType(2), PackOrigin(2), noKeys)
    sources.add newCompositePackSource(world)
  if self.cachedPacksAdded:
    var cached: seq[PackSource]
    cached.add newDirectoryPackSource(self.getCachedResourcePacksPath(), PackType(1), PackOrigin(4), self.contentKeys)
    cached.add newDirectoryPackSource(self.getCachedResourcePacksPath(), PackType(2), PackOrigin(4), self.contentKeys)
    sources.add newCompositePackSource(cached)
  var builtin: seq[PackSource]
  builtin.add newInPackagePackSource(PackType(1))
  builtin.add newDirectoryPackSource(self.getResourcePacksPath(), PackType(1), PackOrigin(3), noKeys)
  builtin.add newInPackagePackSource(PackType(2))
  builtin.add newDirectoryPackSource(self.getBehaviorPacksPath(), PackType(2), PackOrigin(3), noKeys)
  sources.add newCompositePackSource(builtin)
  var premium: seq[PackSource]
  premium.add newDirectoryPackSource(AppPlatform.singleton().getInternalStoragePath() & "/premium_cache", PackType(1), PackOrigin(5), noKeys)
  premium.add newDirectoryPackSource(AppPlatform.singleton().getInternalStoragePath() & "/premium_cache", PackType(2), PackOrigin(5), noKeys)
  sources.add newCompositePackSource(premium)
  self.packSource = newCompositePackSource(sources)

proc addPackFromManifest(self: ResourcePackRepository, manifest: PackManifest) =
  var pack: ResourcePack = nil
  if int32(manifest.getPackOrigin()) == 1:
    if McFile.exists(manifest.getLocation().getFullPath() & "/" & PackManifestFactory.MANIFEST_PATH) or
        McFile.exists(manifest.getLocation().getFullPath() & "/" & PackManifestFactory.MANIFEST_PATH_OLD):
      pack = newResourcePack(newDirectoryPackAccessStrategy(manifest.getLocation(), false),
                             manifest.getPackCategory(), manifest.getPackOrigin(), manifest.isHidden())
    else:
      var contentId = ""
      if EncryptedFileInterface.isEncryptedZip(manifest.getLocation().getFullPath(), contentId,
                                               manifest.getLocation().fileSystem):
        pack = newResourcePack(newZipPackAccessStrategy(manifest.getLocation(), true, Util.EMPTY_STRING),
                               manifest.getPackCategory(), manifest.getPackOrigin(), false)
  else:
    let fileSystem = manifest.getLocation().fileSystem
    let files = AppPlatform.singleton().getFileInterface(fileSystem)
    let fullPath = manifest.getLocation().getFullPath()
    var contentKey = ""
    var encrypted = false
    discard McFile.forEachIn(fullPath, false, proc (path: string, info: pointer) {.closure, raises: [].} =
      var contentId = ""
      if EncryptedFileInterface.isEncryptedZip(path, contentId, fileSystem):

        encrypted = true)
    if McFile.isDirectory(fullPath):
      if encrypted:
        var location = manifest.getLocation()
        if location.unk8.len == 0:
          location.unk8 = contentKey
        pack = newResourcePack(newDirectoryPackWithEncryptionAccessStrategy(location),
                               manifest.getPackCategory(), manifest.getPackOrigin(), false)
        if location.unk8.len == 0:
          pack.setError()
      else:
        pack = newResourcePack(newDirectoryPackAccessStrategy(manifest.getLocation(), true),
                               manifest.getPackCategory(), manifest.getPackOrigin(), false)
    elif files.getFileType(fullPath, fileSystem) == 1:
      pack = newResourcePack(newZipPackAccessStrategy(manifest.getLocation(), false, Util.EMPTY_STRING),
                             manifest.getPackCategory(), manifest.getPackOrigin(), false)
    else:
      var contentId = ""
      if EncryptedFileInterface.isEncryptedZip(fullPath, contentId, fileSystem):
        pack = newResourcePack(newZipPackAccessStrategy(manifest.getLocation(), true, Util.EMPTY_STRING),
                               manifest.getPackCategory(), manifest.getPackOrigin(), false)
  if pack != nil:
    pack.setManifest(newPackManifest(manifest))
    discard self.addResourcePack(pack)

proc loadPacks(self: ResourcePackRepository) {.impl: "resourcepackrepository_loadPacks".} =
  let self {.cursor.} = self
  var loaded = self.packSource.load(self.manifestFactory[], self.entitlementManager)
  self.packLoadingReport = cloneSourceReport(loaded)
  self.packSource.resolveUpgradeDependencies(loaded)
  self.packSource.forEachPackManifestConst(proc (manifest: PackManifest) {.closure, raises: [].} =
    self.addPackFromManifest(manifest))
  var valid: ResourcePackRepositoryKnownPackContainer
  var invalid: ResourcePackRepositoryKnownPackContainer
  for _, report in loaded.reports.pairs:
    let location = report.getLocation()
    var info: ResourcePackRepositoryKnownPackInfo
    construct(info)
    info.location = location
    info.identity = report.getIdentity()
    if not report.hasErrors():
      if not valid.hasPack(info):
        valid.addPack(info)
    else:
      self.addInvalidPack(location, report.getPackType())
      if not invalid.hasPack(info):
        invalid.addPack(info)
  self.validateDependencies()
  self.updateKnownUserPacks(valid, KnownPackType(0))
  self.updateKnownUserPacks(invalid, KnownPackType(1))

proc findBuiltIn(self: ResourcePackRepository, uuid: string): ResourcePack =
  var version: SemVersion
  construct(version, 0'u16, 0'u16, 1'u16, "", "", false)
  let wanted = initPackIdVersion(MceUUID.fromString(uuid), version)
  for pack in self.allResourcePacks:
    let id = pack.getPackId()
    if id.hi == wanted.id.hi and id.lo == wanted.id.lo and pack.getVersion() == wanted.version:
      return pack
  nil

proc findVanillaPacks(self: ResourcePackRepository) {.impl: "resourcepackrepository_findVanillaPacks".} =
  self.unk18 = self.findBuiltIn("0575c61f-a5da-4b7f-9961-ffda2908861e")
  self.unk1c = self.findBuiltIn("fe9f8597-5454-481a-8730-8d070a8e2e58")
  self.unk24 = self.findBuiltIn("7b0f36ed-03c7-4fdf-8ba9-44ce20668861")
  self.unk28 = self.findBuiltIn("c06fdb39-0663-4e31-890d-3badd1757e4d")
  self.unk20 = self.findBuiltIn("c18e65aa-7b21-4637-9b63-8ad63622ef01")
  self.unk2c = self.findBuiltIn("6989C411-4355-4756-9163-51C1DF5EF677")

proc getResourcePacksPath(self: ResourcePackRepository): string {.impl: "resourcepackrepository_getResourcePacksPath".} =
  self.filePathManager[].getUserDataPath() & ResourcePackRepository.RESOURCE_PACKS_PATH

proc getBehaviorPacksPath(self: ResourcePackRepository): string {.impl: "resourcepackrepository_getBehaviorPacksPath".} =
  self.filePathManager[].getUserDataPath() & ResourcePackRepository.BEHAVIOR_PACK_PATH

proc getSkinPacksPath(self: ResourcePackRepository): string {.impl: "resourcepackrepository_getSkinPacksPath".} =
  self.filePathManager[].getUserDataPath() & ResourcePackRepository.SKIN_PACKS_PATH

proc getTemplatePacksPath(self: ResourcePackRepository): string {.impl: "resourcepackrepository_getTemplatePacksPath".} =
  self.filePathManager[].getUserDataPath() & ResourcePackRepository.TEMPLATE_PACK_PATH

proc construct(self: var ResourcePackRepositoryKnownPackInfo) {.impl: "resourcepackrepository_constructV2".} =
  self.fromDisk = false
  self.location.path = ""
  self.location.fileSystem = ResourceFileSystem(0)
  self.location.unk8 = ""
  construct(self.identity)

proc addInvalidPack(self: ResourcePackRepository, location: ResourceLocation, packType: PackType) {.impl: "resourcepackrepository_addInvalidPack".} =
  case int8(packType)
  of 0:
    if location notin self.invalidPacks0:
      self.invalidPacks0.add location
  of 1:
    if location notin self.invalidPacks1:
      self.invalidPacks1.add location
  of 2:
    if location notin self.invalidPacks2:
      self.invalidPacks2.add location
  of 3:
    if location notin self.invalidPacks3:
      self.invalidPacks3.add location
  else:
    discard

proc hasPack(self: ResourcePackRepositoryKnownPackContainer, info: ResourcePackRepositoryKnownPackInfo): bool {.impl: "resourcepackrepository_hasPack".} =
  for pack in self.packs:
    if pack.identity == info.identity:
      return true
  for pack in self.packs:
    if pack.location.path == info.location.path and int32(pack.location.fileSystem) == int32(info.location.fileSystem):
      return true
  false

proc addPack(self: var ResourcePackRepositoryKnownPackContainer, info: ResourcePackRepositoryKnownPackInfo) {.impl: "resourcepackrepository_addPack".} =
  self.packs.add info

proc destruct(self: var ResourcePackRepositoryKnownPackInfo) {.impl: "resourcepackrepository_destruct".} =
  discard

proc validateDependencies(self: ResourcePackRepository) {.impl: "resourcepackrepository_validateDependencies".} =
  for pack in self.allResourcePacks:
    if PackDependencyManager.hasMissingDependencies(self.packSource, pack.getManifest()):
      pack.setError()

proc updateKnownUserPacks(self: ResourcePackRepository, container: var ResourcePackRepositoryKnownPackContainer, knownType: KnownPackType) {.impl: "resourcepackrepository_updateKnownUserPacks".} =
  var previous: ResourcePackRepositoryKnownPackContainer
  self.loadLastKnownUserPacks(previous, knownType)
  self.detectKnownPacksChange(container, previous, knownType)
  self.saveKnownUserPacks(container, knownType)

proc getCachedResourcePacksPath(self: ResourcePackRepository): string {.impl: "resourcepackrepository_getCachedResourcePacksPath".} =
  AppPlatform.singleton().getTempPath() & "/" & ResourcePackRepository.RESOURCE_PACK_DOWNLOAD_CACHE_PATH

proc getPremiumPackPath(T: typedesc[ResourcePackRepository]): string {.impl: "resourcepackrepository_getPremiumPackPath".} =
  AppPlatform.singleton().getInternalStoragePath() & "/premium_cache"

proc getResourcePackForPackId(self: ResourcePackRepository, identity: PackIdVersion): ResourcePack {.impl: "resourcepackrepository_getResourcePackForPackId".} =
  for pack in self.allResourcePacks:
    let id = pack.getPackId()
    if id.hi == identity.id.hi and id.lo == identity.id.lo and pack.getVersion() == identity.version:
      return pack
  nil

proc destruct(self: ResourcePackRepository) {.impl: "resourcepackrepository_destructV2".} =
  discard

proc addResourcePack(self: ResourcePackRepository, pack: ResourcePack): ResourcePack {.impl: "resourcepackrepository_addResourcePack".} =
  if pack == nil or pack.error:
    return nil
  let id = pack.getPackId()
  let version = pack.getVersion()
  for known in self.allResourcePacks:
    let knownId = known.getPackId()
    if knownId.hi == id.hi and knownId.lo == id.lo and known.getVersion() == version and int32(known.origin) == int32(pack.origin):
      return nil
  self.allResourcePacks.add pack
  stdSort(self.allResourcePacks, proc (a, b: ResourcePack): bool {.closure, raises: [].} =
    int32(a.origin) == 2 and int32(b.origin) != 2)
  pack

proc packExists(self: ResourcePackRepository, id: MceUUID, version: SemVersion, origin: PackOrigin): bool {.impl: "resourcepackrepository_packExists".} =
  for pack in self.allResourcePacks:
    let packId = pack.getPackId()
    if packId.hi == id.hi and packId.lo == id.lo and pack.getVersion() == version and int32(pack.origin) == int32(origin):
      return true
  false

proc getResourcePackInPath(self: ResourcePackRepository, path: string): ResourcePack {.impl: "resourcepackrepository_getResourcePackInPath".} =
  let wanted = McFile.cleanPath(path)
  for pack in self.allResourcePacks:
    if McFile.cleanPath(pack.getResourceLocation().getFullPath()) == wanted:
      return pack
  nil

proc isResourcePackLoaded(self: ResourcePackRepository, identity: PackIdVersion, origin: PackOrigin): bool {.impl: "resourcepackrepository_isResourcePackLoaded".} =
  for pack in self.allResourcePacks:
    let id = pack.getPackId()
    if id.hi == identity.id.hi and id.lo == identity.id.lo and pack.getVersion() == identity.version and int32(pack.origin) == int32(origin):
      return true
  false

proc getPackLoadingReport(self: ResourcePackRepository): ref PackSourceReport {.impl: "resourcepackrepository_getPackLoadingReport".} =
  self.packLoadingReport

proc getResourcePacksByPackId(self: ResourcePackRepository, identities: seq[PackIdVersion], output: var seq[ResourcePack]) {.impl: "resourcepackrepository_getResourcePacksByPackId".} =
  for identity in identities:
    for pack in self.allResourcePacks:
      let id = pack.getPackId()
      if id.hi == identity.id.hi and id.lo == identity.id.lo and pack.getVersion() == identity.version:
        if pack != nil:
          output.add pack
        break

proc getResourcePackSatisfiesPackId(self: ResourcePackRepository, identity: PackIdVersion, a1: bool): ResourcePack {.impl: "resourcepackrepository_getResourcePackSatisfiesPackId".} =
  for pack in self.allResourcePacks:
    let candidate = initPackIdVersion(pack.getPackId(), pack.getVersion())
    if candidate.satisfies(identity):

      return pack
  nil

proc getResourcePackContainingModule(self: ResourcePackRepository, identity: PackIdVersion): ResourcePack {.impl: "resourcepackrepository_getResourcePackContainingModule".} =
  for pack in self.allResourcePacks:
    if pack.getManifest().hasModule(identity):
      return pack
  nil

proc addCachedResourcePacks(self: ResourcePackRepository, contentKeys: ptr HashMap[string, string]) {.impl: "resourcepackrepository_addCachedResourcePacks".} =
  self.cachedPacksAdded = true
  if contentKeys != nil:
    self.contentKeys = contentKeys[]
  self.generatePackSource()
  self.loadPacks()

proc refreshPacks(self: ResourcePackRepository) {.impl: "resourcepackrepository_refreshPacks".} =
  self.loadPacks()

proc addWorldResourcePacks(self: ResourcePackRepository, worldPath: string) {.impl: "resourcepackrepository_addWorldResourcePacks".} =
  self.removePacksLoadedFromWorld(false)
  self.worldPath = worldPath
  self.generatePackSource()
  self.loadPacks()

proc removePacksLoadedFromWorld(self: ResourcePackRepository, a0: bool) {.impl: "resourcepackrepository_removePacksLoadedFromWorld".} =
  var i = 0
  while i < self.allResourcePacks.len:
    if int32(self.allResourcePacks[i].origin) == 2:
      self.allResourcePacks.delete(i)
    else:
      inc i
  self.worldPath = ""
  if a0:
    self.generatePackSource()

proc removePacksLoadedFromCache(self: ResourcePackRepository, a0: bool) {.impl: "resourcepackrepository_removePacksLoadedFromCache".} =
  var i = 0
  while i < self.allResourcePacks.len:
    if int32(self.allResourcePacks[i].origin) == 4:
      self.allResourcePacks.delete(i)
    else:
      inc i
  self.cachedPacksAdded = false
  self.contentKeys.clear()
  if a0:
    self.generatePackSource()

proc getKnownPacksPath(self: ResourcePackRepository, knownType: KnownPackType): string {.impl: "resourcepackrepository_getKnownPacksPath".} =
  if int32(knownType) == 1:
    self.getKnownInvalidPacksPath()
  elif int32(knownType) == 0:
    self.getKnownValidPacksPath()
  else:
    ""

proc getKnownValidPacksPath(self: ResourcePackRepository): string {.impl: "resourcepackrepository_getKnownValidPacksPath".} =
  var location: ResourceLocation
  location.path = ResourcePackRepository.KNOWN_VALID_PACKS_FILE_NAME
  location.fileSystem = ResourceFileSystem(3)
  location.unk8 = ""
  location.getFullPath()

proc getKnownInvalidPacksPath(self: ResourcePackRepository): string {.impl: "resourcepackrepository_getKnownInvalidPacksPath".} =
  var location: ResourceLocation
  location.path = ResourcePackRepository.KNOWN_INVALID_PACKS_FILE_NAME
  location.fileSystem = ResourceFileSystem(3)
  location.unk8 = ""
  location.getFullPath()

proc getInactivePacks(self: ResourcePackRepository, active: seq[ResourcePack], output: var seq[ResourcePack], stackType: ResourcePackStackType) {.impl: "resourcepackrepository_getInactivePacks".} =
  case int32(stackType)
  of 3: self.getResourcePacksNotIn(active, output, PackType(1), true)
  of 2: self.getResourcePacksNotIn(active, output, PackType(2), true)
  of 1: self.getResourcePacksNotIn(active, output, PackType(1), false)
  else: discard

proc getResourcePacksNotIn(self: ResourcePackRepository, packs: seq[ResourcePack], output: var seq[ResourcePack], packType: PackType, a3: bool) {.impl: "resourcepackrepository_getResourcePacksNotIn".} =
  for pack in self.allResourcePacks:
    if (pack != self.unk18 or not a3) and pack != self.unk1c:
      if int8(pack.getManifest().getPackType()) == int8(packType) and pack notin packs:
        output.add pack

proc deleteResourcePackCache(T: typedesc[ResourcePackRepository]) {.impl: "resourcepackrepository_deleteResourcePackCache".} =
  discard McFile.deleteDirectory(AppPlatform.singleton().getTempPath() & "/" & ResourcePackRepository.RESOURCE_PACK_DOWNLOAD_CACHE_PATH, true)

proc loadLastKnownUserPacks(self: ResourcePackRepository, container: var ResourcePackRepositoryKnownPackContainer, knownType: KnownPackType) {.impl: "resourcepackrepository_loadLastKnownUserPacks".} =
  let path =
    if int32(knownType) == 1: self.getKnownInvalidPacksPath()
    elif int32(knownType) == 0: self.getKnownValidPacksPath()
    else: ""
  if not McFile.exists(path):
    return

  let stream = fstreamOpen(path, 0x18)
  let text = readTextStream(stream)
  var root = jsonNull()
  if jsonParse(text, root, true) and root.isArray:
    for entry in root:
      if not entry.isObject:
        continue
      var info: ResourcePackRepositoryKnownPackInfo
      construct(info)
      info.location.fileSystem = ResourceUtil.pathFromString(entry["file_system"].asString(""))
      if int32(info.location.fileSystem) == 9:
        continue
      info.location.path = entry["path"].asString("")
      info.fromDisk = entry["from_disk"].asBool(false)
      info.identity.id = MceUUID.fromString(entry["uuid"].asString(Util.EMPTY_STRING))
      discard SemVersion.fromString(entry["version"].asString(Util.EMPTY_STRING), info.identity.version)
      let hashes = entry["hashes"]
      if not hashes.isNull:
        for hash in hashes:
          if hash.isString:
            info.hashes.add hash.asString("")
      container.packs.add info
  fstreamClose(stream)
  fstreamDestroy(stream)

proc packChecksum(path: string): string =
  if not McFile.isDirectory(path):
    CryptoUtils.getFileChecksum(path)
  else:
    CryptoUtils.getDirectroyChecksum(path)

proc createForCheck(self: ResourcePackRepository, location: ResourceLocation) =
  let report = newPackReport()
  var noKeys: HashMap[string, string]
  discard self.manifestFactory[].create(location, self.entitlementManager, report, noKeys)

proc detectKnownPacksChange(self: ResourcePackRepository, container: var ResourcePackRepositoryKnownPackContainer, previous: ResourcePackRepositoryKnownPackContainer, knownType: KnownPackType) {.impl: "resourcepackrepository_detectKnownPacksChange".} =
  for info in previous.packs:
    if not container.hasPack(info):
      container.packs.add info
  for i in 0 ..< container.packs.len:
    var known = previous.getPack(container.packs[i].identity)
    if known == nil:
      known = previous.getPack(container.packs[i].location)
    if known != nil:
      container.packs[i].fromDisk = known.fromDisk
      container.packs[i].location = known.location
      container.packs[i].hashes = known.hashes
      if container.packs[i].fromDisk:
        let hash = packChecksum(container.packs[i].location.getFullPath())
        if hash notin container.packs[i].hashes:
          container.packs[i].hashes.add hash
          self.createForCheck(container.packs[i].location)
    else:
      let fullPath = container.packs[i].location.getFullPath()
      if int32(knownType) == 1:
        if int32(container.packs[i].location.fileSystem) != 1:
          container.packs[i].fromDisk = true
        self.createForCheck(container.packs[i].location)
      elif int32(knownType) == 0:
        let pack = self.getResourcePackInPath(fullPath)
        if pack != nil and int32(pack.category) == 3:
          container.packs[i].fromDisk = true

      if container.packs[i].fromDisk:
        container.packs[i].hashes.add packChecksum(container.packs[i].location.getFullPath())

proc saveKnownUserPacks(self: ResourcePackRepository, container: var ResourcePackRepositoryKnownPackContainer, knownType: KnownPackType) {.impl: "resourcepackrepository_saveKnownUserPacks".} =
  let path =
    if int32(knownType) == 1: self.getKnownInvalidPacksPath()
    elif int32(knownType) == 0: self.getKnownValidPacksPath()
    else: ""
  if McFile.exists(path):
    discard McFile.deleteFile(path)
  discard McFile.createFile(path)
  let stream = fstreamOpen(path, 0x18)
  if fstreamRdstate(stream) == 0:
    var root = jsonNull()
    for pack in container.packs:
      var entry = jsonNull()
      entry["path"] = toJson(pack.location.path)
      entry["file_system"] = toJson(ResourceUtil.stringFromPath(pack.location.fileSystem))
      entry["uuid"] = toJson(pack.identity.id.asString())
      entry["version"] = toJson(pack.identity.version.asString())
      if pack.fromDisk:
        entry["from_disk"] = toJson(pack.fromDisk)
        if pack.hashes.len != 0:
          var hashes = jsonNull()
          for hash in pack.hashes:
            hashes.append(toJson(hash))
          entry["hashes"] = hashes
      root.append(entry)
    fstreamWrite(stream, jsonWriteStyledStream(root, "\t"))
    fstreamClose(stream)
  fstreamDestroy(stream)

proc getPacks(self: var ResourcePackRepositoryKnownPackContainer): var seq[ResourcePackRepositoryKnownPackInfo] {.impl: "resourcepackrepository_getPacks".} =
  self.packs

proc getPacks(self: ResourcePackRepositoryKnownPackContainer): seq[ResourcePackRepositoryKnownPackInfo] {.impl: "resourcepackrepository_getPacksV2".} =
  self.packs

proc getPack(self: var ResourcePackRepositoryKnownPackContainer, identity: PackIdVersion): ptr ResourcePackRepositoryKnownPackInfo {.impl: "resourcepackrepository_getPack".} =
  for i in 0 ..< self.packs.len:
    if self.packs[i].identity == identity:
      return addr self.packs[i]
  nil

proc getPack(self: var ResourcePackRepositoryKnownPackContainer, location: ResourceLocation): ptr ResourcePackRepositoryKnownPackInfo {.impl: "resourcepackrepository_getPackV2".} =
  for i in 0 ..< self.packs.len:
    if self.packs[i].location.path == location.path and int32(self.packs[i].location.fileSystem) == int32(location.fileSystem):
      return addr self.packs[i]
  nil

proc addPack2(self: var ResourcePackRepositoryKnownPackContainer, info: ResourcePackRepositoryKnownPackInfo) {.impl: "resourcepackrepository_addPack2".} =
  self.packs.add info

proc getPack(self: ResourcePackRepositoryKnownPackContainer, identity: PackIdVersion): ptr ResourcePackRepositoryKnownPackInfo {.impl: "resourcepackrepository_getPackV3".} =
  for i in 0 ..< self.packs.len:
    if self.packs[i].identity == identity:
      return unsafeAddr self.packs[i]
  nil

proc getPack(self: ResourcePackRepositoryKnownPackContainer, location: ResourceLocation): ptr ResourcePackRepositoryKnownPackInfo {.impl: "resourcepackrepository_getPackV4".} =
  for i in 0 ..< self.packs.len:
    if self.packs[i].location.path == location.path and int32(self.packs[i].location.fileSystem) == int32(location.fileSystem):
      return unsafeAddr self.packs[i]
  nil

proc getPacksByResourceLocation(self: ResourcePackRepository, origin: PackOrigin): seq[ResourcePack] {.impl: "resourcepackrepository_getPacksByResourceLocation".} =
  for pack in self.allResourcePacks:
    if int32(pack.origin) == int32(origin):
      result.add pack

proc addKnownPackFromImport(self: ResourcePackRepository, manifest: PackManifest) {.impl: "resourcepackrepository_addKnownPackFromImport".} =
  var container: ResourcePackRepositoryKnownPackContainer
  self.loadLastKnownUserPacks(container, KnownPackType(0))
  let identity = manifest.getIdentity()
  let location = manifest.getLocation()
  for pack in container.packs:
    if pack.identity == identity:
      return
  for pack in container.packs:
    if pack.location.path == location.path and int32(pack.location.fileSystem) == int32(location.fileSystem):
      return
  var info: ResourcePackRepositoryKnownPackInfo
  construct(info)
  info.fromDisk = false
  info.location = location
  info.identity = identity
  container.packs.add info
  self.saveKnownUserPacks(container, KnownPackType(0))

proc getInvalidPacks(self: ResourcePackRepository, packType: PackType): seq[ResourceLocation] {.impl: "resourcepackrepository_getInvalidPacks".} =
  case int8(packType)
  of 1: self.invalidPacks1
  of 2: self.invalidPacks2
  of 3: self.invalidPacks3
  else: self.invalidPacks0

proc getInvalidPacks(self: ResourcePackRepository, filter: InvalidPacksFilterGroup): seq[ResourceLocation] {.impl: "resourcepackrepository_getInvalidPacksV2".} =
  for packType in filter.filters:
    result.add self.getInvalidPacks(packType)

proc deletePack(self: ResourcePackRepository, location: ResourceLocation) {.impl: "resourcepackrepository_deletePack".} =
  let fullPath = location.getFullPath()
  var deleted: bool
  if not McFile.isDirectory(fullPath):
    deleted = McFile.deleteFile(fullPath)
  else:
    deleted = McFile.deleteDirectory(fullPath, true)
  if deleted:
    self.untrackInvalidPack(location)

proc untrackInvalidPack(self: ResourcePackRepository, location: ResourceLocation) {.impl: "resourcepackrepository_untrackInvalidPack".} =
  let i1 = self.invalidPacks1.find(location)
  if i1 >= 0:
    self.invalidPacks1.delete(i1)
  let i2 = self.invalidPacks2.find(location)
  if i2 >= 0:
    self.invalidPacks2.delete(i2)
  let i3 = self.invalidPacks3.find(location)
  if i3 >= 0:
    self.invalidPacks3.delete(i3)
  let i0 = self.invalidPacks0.find(location)
  if i0 >= 0:
    self.invalidPacks0.delete(i0)

proc removePack(self: ResourcePackRepository, location: ResourceLocation): bool {.impl: "resourcepackrepository_removePack".} =
  let wanted = location
  for i in 0 ..< self.allResourcePacks.len:
    let known = self.allResourcePacks[i].getResourceLocation()
    if known.path == wanted.path and int32(known.fileSystem) == int32(wanted.fileSystem):
      self.allResourcePacks.delete(i)
      break
  true

proc updateVanillaPacks(self: ResourcePackRepository) {.impl: "resourcepackrepository_updateVanillaPacks".} =
  self.loadPacks()
  self.findVanillaPacks()

proc reloadUserPacks(self: ResourcePackRepository, callback: proc (a0: ResourcePack) {.closure, raises: [].}) {.impl: "resourcepackrepository_reloadUserPacks".} =
  var removed: seq[ResourcePack]
  var i = 0
  while i < self.allResourcePacks.len:
    discard self.allResourcePacks[i].getManifest().getLocation().getFullPath()
    if int32(self.allResourcePacks[i].category) == 3:
      removed.add self.allResourcePacks[i]
      self.allResourcePacks.delete(i)
    else:
      inc i
  if callback != nil:
    while removed.len != 0:
      callback(removed[0])
      removed.delete(0)
  removed.setLen(0)
  self.generatePackSource()
  self.loadPacks()

proc getExpectedFileExtensions(T: typedesc[ResourcePackRepository]): seq[string] {.impl: "resourcepackrepository_getExpectedFileExtensions".} =
  ResourcePackRepository.EXPECTED_EXTENSIONS

proc construct(self: var ResourcePackRepositoryKnownPackInfo, other: ResourcePackRepositoryKnownPackInfo) {.impl: "resourcepackrepository_constructV3".} =
  self = other
