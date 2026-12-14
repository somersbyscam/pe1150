import api

proc destruct(self: WorldTemplateInfo) {.impl: "worldtemplateinfo_destruct".} =
  discard

proc construct(self: WorldTemplateInfo, manifest: WorldTemplatePackManifest, premiumLocked: bool) {.impl: "worldtemplateinfo_construct".} =
  self.unk0 = 5
  self.worldName = manifest.getName()
  self.description = manifest.getDescription()
  self.authors = ""
  self.version = manifest.getIdentity().version.asString()
  self.worldPath = manifest.getLocation().getFullPath()
  self.premiumLocked = premiumLocked
  self.gameType = GameTypeConv.gameTypeToString(manifest.getGameType())
  self.worldIconPath = ""
  self.packManifest = manifest
  for author in manifest.getMetaData().authors:
    if self.authors.len != 0:
      self.authors.add ", "
    self.authors.add author
  if self.authors.len == 0:
    self.authors = "pack.authors.none"
  let origin = int8(manifest.getManifestOrigin())
  if origin == 0:
    if McFile.exists(self.worldPath & "/custom_icon.jpeg"):
      self.worldIconPath = self.worldPath & "/custom_icon.jpeg"
    elif McFile.exists(self.worldPath & "/world_icon.jpeg"):
      self.worldIconPath = self.worldPath & "/world_icon.jpeg"
  elif origin == 1:
    if ZipUtils.exists(self.worldPath, "custom_icon.jpeg"):
      self.worldIconPath = self.worldPath & "/custom_icon.jpeg"
    elif ZipUtils.exists(self.worldPath, "world_icon.jpeg"):
      self.worldIconPath = self.worldPath & "/world_icon.jpeg"

proc getWorldName(self: WorldTemplateInfo): string {.impl: "worldtemplateinfo_getWorldName".} =
  self.worldName

proc getDescription(self: WorldTemplateInfo): string {.impl: "worldtemplateinfo_getDescription".} =
  self.description

proc getAuthors(self: WorldTemplateInfo): string {.impl: "worldtemplateinfo_getAuthors".} =
  self.authors

proc getVersion(self: WorldTemplateInfo): string {.impl: "worldtemplateinfo_getVersion".} =
  self.version

proc getWorldPath(self: WorldTemplateInfo): string {.impl: "worldtemplateinfo_getWorldPath".} =
  self.worldPath

proc getPackManifest(self: WorldTemplateInfo): WorldTemplatePackManifest {.impl: "worldtemplateinfo_getPackManifest".} =
  self.packManifest

proc isPremium(self: WorldTemplateInfo): bool {.impl: "worldtemplateinfo_isPremium".} =
  int32(self.packManifest.getPackCategory()) == 2

proc isVirtualCatalogItem(self: WorldTemplateInfo): bool {.impl: "worldtemplateinfo_isVirtualCatalogItem".} =
  int8(self.packManifest.getManifestOrigin()) == 3

proc isPremiumLocked(self: WorldTemplateInfo): bool {.impl: "worldtemplateinfo_isPremiumLocked".} =
  self.premiumLocked

proc getGameType(self: WorldTemplateInfo): string {.impl: "worldtemplateinfo_getGameType".} =
  self.gameType

proc getWorldIconPath(self: WorldTemplateInfo): string {.impl: "worldtemplateinfo_getWorldIconPath".} =
  self.worldIconPath
