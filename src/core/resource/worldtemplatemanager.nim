import api

proc construct(self: var WorldTemplateManager, entitlements: var EntitlementManager, factory: var PackManifestFactory, contentCatalog: var ContentCatalogService) {.impl: "worldtemplatemanager_construct".} =
  self.entitlementManager = addr entitlements
  self.manifestFactory = addr factory
  self.worldTemplates = @[]
  self.foundNewTemplates = false
  var noKeys: HashMap[string, string]
  var sources: seq[PackSource]
  sources.add newDirectoryPackSource(ExternalContentManager.getTemplateFolder(), PackType(3), PackOrigin(3), noKeys)
  sources.add newDirectoryPackSource(ResourcePackRepository.getPremiumPackPath(), PackType(3), PackOrigin(5), noKeys)
  sources.add newInPackagePackSource(PackType(3))
  self.packSource = newCompositePackSource(sources)

proc foundNewWorldTemplates(self: var WorldTemplateManager): bool {.impl: "worldtemplatemanager_foundNewWorldTemplates".} =
  result = self.foundNewTemplates
  self.foundNewTemplates = false

proc addTemplate(self: ptr WorldTemplateManager, manifest: PackManifest) =
  var locked = false
  if int32(manifest.getPackCategory()) == 2:
    locked = false
    if int8(manifest.getManifestOrigin()) == 3:
      for info in self.worldTemplates:
        let known = info.getPackManifest().getIdentity().id
        let id = manifest.getIdentity().id
        if known.hi == id.hi and known.lo == id.lo:
          return
  self.worldTemplates.add newWorldTemplateInfo(WorldTemplatePackManifest(manifest), locked)

proc populateWorldTemplates(self: var WorldTemplateManager) {.impl: "worldtemplatemanager_populateWorldTemplates".} =
  self.worldTemplates.setLen(0)
  discard self.packSource.load(self.manifestFactory[], self.entitlementManager)
  let manager = addr self
  self.packSource.forEachPackManifest(proc (manifest: PackManifest) {.closure, raises: [].} =
    addTemplate(manager, manifest))

proc getForEachManifestCallback(self: var WorldTemplateManager): WorldTemplateManifestCallback {.impl: "worldtemplatemanager_getForEachManifestCallback".} =
  let manager = addr self
  result = proc (manifest: PackManifest) {.closure, raises: [].} =
    addTemplate(manager, manifest)

proc getWorldTemplateAtIndex(self: var WorldTemplateManager, index: int32): WorldTemplateInfo {.impl: "worldtemplatemanager_getWorldTemplateAtIndex".} =
  if index >= 0 and index < int32(self.worldTemplates.len): self.worldTemplates[index] else: nil

proc isValidWorld(self: WorldTemplateManager, index: int32): bool {.impl: "worldtemplatemanager_isValidWorld".} =
  index >= 0 and index < int32(self.worldTemplates.len)

proc getWorldTemplateAtIndex(self: WorldTemplateManager, index: int32): WorldTemplateInfo {.impl: "worldtemplatemanager_getWorldTemplateAtIndexV2".} =
  if index >= 0 and index < int32(self.worldTemplates.len): self.worldTemplates[index] else: nil

proc findInstalledWorldTemplateByPackId(self: WorldTemplateManager, identities: seq[PackIdVersion]): WorldTemplateInfo {.impl: "worldtemplatemanager_findInstalledWorldTemplateByPackId".} =
  for info in self.worldTemplates:
    for identity in identities:
      if not info.isVirtualCatalogItem():
        let id = info.getPackManifest().getIdentity().id
        if id.hi == identity.id.hi and id.lo == identity.id.lo:
          result = info
          break

proc findInstalledWorldTemplateByName(self: WorldTemplateManager, name: string): WorldTemplateInfo {.impl: "worldtemplatemanager_findInstalledWorldTemplateByName".} =
  for info in self.worldTemplates:
    if not info.isVirtualCatalogItem():
      if info.getWorldName() == name:
        return info
  nil

proc getWorldTemplateSize(self: WorldTemplateManager): int32 {.impl: "worldtemplatemanager_getWorldTemplateSize".} =
  int32(self.worldTemplates.len)

proc isWorldTemplateInstalled(self: WorldTemplateManager, identity: PackIdVersion): bool {.impl: "worldtemplatemanager_isWorldTemplateInstalled".} =
  for info in self.worldTemplates:
    if not info.isVirtualCatalogItem():
      let id = info.getPackManifest().getIdentity().id
      if id.hi == identity.id.hi and id.lo == identity.id.lo:
        return true
  false
