import std/strutils
import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: ResourcePack, strategy: PackAccessStrategy, category: PackCategory, origin: PackOrigin, hidden: bool) {.impl: "resourcepack_construct".} =
  self.hidden = hidden
  self.error = false
  self.accessStrategy = strategy
  self.category = category
  self.origin = origin
  self.subPack = nil
  self.manifest = nil
  self.iconPath = ""
  self.accessStrategy.generateAssetSet()

proc generateAssetSet(self: ResourcePack) {.impl: "resourcepack_generateAssetSet".} =
  self.accessStrategy.generateAssetSet()

proc destruct(self: ResourcePack) {.impl: "resourcepack_destruct".} =
  discard

proc getPackId(self: ResourcePack): MceUUID {.impl: "resourcepack_getPackId".} =
  self.manifest.getIdentity().id

proc getVersion(self: ResourcePack): SemVersion {.impl: "resourcepack_getVersion".} =
  self.manifest.getIdentity().version

proc getFile(self: ResourcePack, path: string, output: var string) {.impl: "resourcepack_getFile".} =
  discard self.accessStrategy.getAsset(path, output)

proc getResource(self: ResourcePack, path: string, output: var string): bool {.impl: "resourcepack_getResource".} =
  if self.subPack == nil or not self.subPack.getResource(path, output):
    discard self.accessStrategy.getAsset(path, output)
    return output.len != 0
  true

proc hasResource(self: ResourcePack, path: string): bool {.impl: "resourcepack_hasResource".} =
  if self.subPack == nil or not self.subPack.hasResource(path):
    return self.accessStrategy.hasAsset(path)
  true

proc setLocale(self: ResourcePack, locale: string) {.impl: "resourcepack_setLocale".} =
  self.subPack = nil
  let folder = "texts/" & locale & "/"
  if self.accessStrategy.hasAsset(folder):
    self.subPack = newResourcePack(self.accessStrategy.createSubPack(folder), PackCategory(4), PackOrigin(1), false)

proc hasExtraResourcesForLocale(self: ResourcePack, locale: string): bool {.impl: "resourcepack_hasExtraResourcesForLocale".} =
  self.accessStrategy.hasAsset("texts/" & locale & "/")

proc isZipped(self: ResourcePack): bool {.impl: "resourcepack_isZipped".} =
  self.accessStrategy.getStrategyType() == 1

proc getResourceLocation(self: ResourcePack): ResourceLocation {.impl: "resourcepack_getResourceLocation".} =
  self.accessStrategy.getPackLocation()

proc getFolderName(self: ResourcePack): string {.impl: "resourcepack_getFolderName".} =
  self.accessStrategy.getPackName()

proc setManifest(self: ResourcePack, manifest: PackManifest) {.impl: "resourcepack_setManifest".} =
  self.manifest = manifest
  self.generateIconPath()

proc generateIconPath(self: ResourcePack) {.impl: "resourcepack_generateIconPath".} =
  self.iconPath = self.accessStrategy.getPackLocation().getFullPath()
  if int32(self.manifest.getLocation().fileSystem) != 2:
    if McFile.exists(self.iconPath):
      let i = self.iconPath.find("data/")
      if i != -1:
        self.iconPath = self.iconPath.substr(i + 5)

proc getManifest(self: ResourcePack): PackManifest {.impl: "resourcepack_getManifest".} =
  self.manifest

proc forEachIn(self: ResourcePack, path: string, callback: proc (a0: string) {.closure, raises: [].}, recurse: bool) {.impl: "resourcepack_forEachIn".} =
  self.accessStrategy.forEachIn(path, callback, recurse)

proc setError(self: ResourcePack) {.impl: "resourcepack_setError".} =
  self.hidden = true
  self.error = true

proc getIconPath(self: ResourcePack): string {.impl: "resourcepack_getIconPath".} =
  if self.accessStrategy.getStrategyType() == 1:
    Util.getFileName(self.iconPath) & "/" & ResourcePack.RESOURCE_PACK_ICON_PATH
  else:
    self.iconPath & "/" & ResourcePack.RESOURCE_PACK_ICON_PATH

proc getZipFolder(self: ResourcePack): string {.impl: "resourcepack_getZipFolder".} =
  if self.accessStrategy.getStrategyType() == 1:
    self.iconPath
  else:
    ""

proc gatherResourcePackTelemetry(self: ResourcePack, eventing: MinecraftEventing, index: int32) {.impl: "resourcepack_gatherResourcePackTelemetry".} =
  discard

proc gatherBehaviorPackTelemetry(self: ResourcePack, eventing: MinecraftEventing, index: int32) {.impl: "resourcepack_gatherBehaviorPackTelemetry".} =
  discard

proc generateTextureList(self: ResourcePack) {.impl: "resourcepack_generateTextureList".} =
  if not self.accessStrategy.isWritable():
    return
  var list = jsonNull()
  self.forEachIn("textures/", proc (path: string) {.closure, raises: [].} =
    let dot = path.find('.')
    if dot != -1 and path.len - dot == 4:
      let extension = path.substr(dot + 1)
      if extension == "tga" or extension == "png" or extension == "jpg":
        list.append(toJson(path.substr(0, dot - 1))), true)
  if not list.isNull:
    discard self.accessStrategy.writeAsset(ResourcePack.TEXTURES_LIST_PATH, jsonWriteStyled(list))

proc getDefaultItemIconPath(T: typedesc[ResourcePack]): string {.impl: "resourcepack_getDefaultItemIconPath".} =
  "resource_packs/vanilla/pack_icon.png"

proc getDefaultItemFileSystem(T: typedesc[ResourcePack]): ResourceFileSystem {.impl: "resourcepack_getDefaultItemFileSystem".} =
  ResourceFileSystem(1)

proc getDefaultBugItemIconPath(T: typedesc[ResourcePack]): string {.impl: "resourcepack_getDefaultBugItemIconPath".} =
  "resource_packs/vanilla/bug_pack_icon.png"

proc getDefaultBugItemFileSystem(T: typedesc[ResourcePack]): ResourceFileSystem {.impl: "resourcepack_getDefaultBugItemFileSystem".} =
  ResourceFileSystem(1)
