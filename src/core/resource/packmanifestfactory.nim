import api
import core/resource/coreresourcemanifest

proc contentKeyLookup(T: typedesc[PackManifestFactory], key: string): string {.impl: "packmanifestfactory_contentKeyLookup".} =
  if key notin PackManifestFactory.mContentKeys:
    return ""
  let bytes = PackManifestFactory.mContentKeys.getOrDefault(key)
  var stripped = key
  Util.stringReplace(stripped, "-", "", -1)
  for i in 0 ..< bytes.len:
    if i >= stripped.len:
      break
    result.add char(bytes[i] xor uint8(stripped[i]))

proc construct(self: var PackManifestFactory, eventing: MinecraftEventing) {.impl: "packmanifestfactory_construct".} =
  self.eventing = eventing

proc getLocationWithContentKey(self: var PackManifestFactory, location: var ResourceLocation, entitlements: ptr EntitlementManager, contentKeys: HashMap[string, string], report: PackReport) {.impl: "packmanifestfactory_getLocationWithContentKey".} =
  var contentId = ""
  let fullPath = location.getFullPath()
  if not EncryptedFileInterface.isEncryptedZip(fullPath, contentId, location.fileSystem):
    return
  let identity = initPackIdVersion(contentId, "")
  if contentKeys.len == 0:

    discard
  else:
    let id = identity.id.asString()
    if id in contentKeys:
      location.unk8 = contentKeys.getOrDefault(id)

proc create(self: var PackManifestFactory, location: ResourceLocation, entitlements: ptr EntitlementManager, report: PackReport, contentKeys: HashMap[string, string]): PackManifest {.impl: "packmanifestfactory_create".} =
  var manifest = newPackManifest(ManifestType(0))
  report.setLocation(location)
  var keyed = location
  let fullPath = location.getFullPath()
  self.getLocationWithContentKey(keyed, entitlements, contentKeys, report)
  if keyed.unk8.len == 0:
    let factory = addr self
    let scan = proc (path: string, a1: pointer) {.closure, raises: [].} =

      if path.len < fullPath.len:
        return
      var entry = keyed
      entry.path = location.path & path.substr(fullPath.len)
      factory[].getLocationWithContentKey(entry, entitlements, contentKeys, report)
      if entry.unk8.len != 0:
        keyed.unk8 = entry.unk8
    discard McFile.forEachIn(fullPath, false, scan)
  if report.hasErrors() and report.getErrors()[0].getErrorValue() == 1:
    manifest.setPackType(PackType(7))
    return manifest
  let strategy = PackAccessStrategy.createForResourceLocation(keyed, report)
  if strategy == nil:
    return manifest
  manifest.setLocation(keyed)
  manifest.setManifestOrigin(ManifestOrigin(int8(ord(strategy.getStrategyType() == 1))))
  let stat = McFile.getFileStat(keyed.getFullPath())
  manifest.setLastModifiedDate(stat.mtimeSec)
  let size = strategy.getPackSize()
  if size == high(uint64):
    manifest.setPackSize(0)
  else:
    manifest.setPackSize(size)
  let eventing = self.eventing
  let notify = proc (upgraded: PackManifest, upgradeReport: PackReport) {.closure, raises: [].} =
    eventing.fireEventPackUpgradeAttempt(upgraded, upgradeReport)
  manifestLoad(notify, manifest, strategy, report)
