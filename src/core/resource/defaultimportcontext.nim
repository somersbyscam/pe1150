import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: DefaultImportContext, repository: ResourcePackRepository, eventing: MinecraftEventing, toastManager: var ToastManager, path: string) {.impl: "defaultimportcontext_construct".} =
  self.progress = ZipUtilsZipProgressList(progress: @[])
  self.unk10 = nil
  self.repository = repository
  self.eventing = eventing
  self.toastManager = addr toastManager
  self.importPath = path

proc destruct(self: DefaultImportContext) {.impl: "defaultimportcontext_destruct".} =
  discard

proc prepareForImport(self: DefaultImportContext) {.impl: "defaultimportcontext_prepareForImport".} =
  discard

proc generatePackFolderName(self: DefaultImportContext, manifest: PackManifest): string {.impl: "defaultimportcontext_generatePackFolderName".} =
  result = Util.removeIllegalChars(manifest.getName())
  Util.stringReplace(result, " ", Util.EMPTY_STRING, -1)
  result = Util.removeAllColorCodes(result)
  if Util.utf8len(result, false) > 10:
    result = Util.utf8substring(result, 0, 10)

proc getBehaviorPacksPath(self: DefaultImportContext): string {.impl: "defaultimportcontext_getBehaviorPacksPath".} =
  self.repository.getBehaviorPacksPath()

proc getResourcePacksPath(self: DefaultImportContext): string {.impl: "defaultimportcontext_getResourcePacksPath".} =
  self.repository.getResourcePacksPath()

proc getWorldTemplatePath(self: DefaultImportContext): string {.impl: "defaultimportcontext_getWorldTemplatePath".} =
  AppPlatform.singleton().getUserdataPathForLevels() & ExternalContentManager.TEMPLATE_PATH

proc shouldUnzipToDestination(self: DefaultImportContext, manifest: PackManifest): bool {.impl: "defaultimportcontext_shouldUnzipToDestination".} =
  true

proc notifyImportStarted(self: DefaultImportContext, manifest: PackManifest) {.impl: "defaultimportcontext_notifyImportStarted".} =
  self.pushToast(manifest.getName(), self.getImportTitle(manifest), Util.EMPTY_STRING, self.generateToastData(manifest))

proc pushToast(self: DefaultImportContext, title: string, a1: string, a2: string, data: JsonValue) {.impl: "defaultimportcontext_pushToast".} =
  let name = title & "\xc2\xa7r"
  self.toastManager[].pushToast(ToastMessageType(3), I18n.get(a1, @[name]), I18n.get(a2), jsonWriteFast(data))

proc getImportTitle(self: DefaultImportContext, manifest: PackManifest): string {.impl: "defaultimportcontext_getImportTitle".} =
  case int8(manifest.getPackType())
  of 1: "content.import.started.resource_pack"
  of 2: "content.import.started.behavior_pack"
  of 3: "content.import.started.world_template"
  else: "content.import.started"

proc generateToastData(self: DefaultImportContext, manifest: PackManifest): JsonValue {.impl: "defaultimportcontext_generateToastData".} =
  result = jsonNull()
  var pack: ResourcePack = nil
  if manifest != nil:
    pack = self.repository.getResourcePackForPackId(manifest.getIdentity())
  result["icon_path"] = toJson(if pack == nil: ResourcePack.getDefaultItemIconPath() else: pack.getIconPath())
  let fileSystem = if manifest == nil: ResourcePack.getDefaultItemFileSystem() else: manifest.getLocation().fileSystem
  result["icon_filesystem"] = toJson(ResourceUtil.stringFromPath(fileSystem))
  result["icon_zip"] = toJson(if pack == nil: Util.EMPTY_STRING else: pack.getZipFolder())

proc notifyMultiImportStarted(self: DefaultImportContext, path: string) {.impl: "defaultimportcontext_notifyMultiImportStarted".} =
  discard

proc notifyImportSucceeded(self: DefaultImportContext, success: ImportSuccess, manifest: PackManifest, report: PackReport, path: string) {.impl: "defaultimportcontext_notifyImportSucceeded".} =
  case int32(success)
  of 0:
    self.pushToast(manifest.getName(), "content.import.succeeded", Util.EMPTY_STRING, self.generateToastData(manifest))
  of 1:
    self.pushToast(manifest.getName(), "content.import.succeeded_with_warnings", "content.import.succeeded_with_warnings.subtitle",
                   self.generateErrorToastData(manifest, path, self.importPath))
  else:
    discard

proc generateErrorToastData(self: DefaultImportContext, manifest: PackManifest, a1: string, a2: string): JsonValue {.impl: "defaultimportcontext_generateErrorToastData".} =
  result = jsonNull()
  var pack: ResourcePack = nil
  if manifest != nil:
    pack = self.repository.getResourcePackForPackId(manifest.getIdentity())
  result["icon_path"] = toJson(if pack == nil: ResourcePack.getDefaultItemIconPath() else: pack.getIconPath())
  let fileSystem = if manifest == nil: ResourcePack.getDefaultItemFileSystem() else: manifest.getLocation().fileSystem
  result["icon_filesystem"] = toJson(ResourceUtil.stringFromPath(fileSystem))
  result["icon_zip"] = toJson(if pack == nil: Util.EMPTY_STRING else: pack.getZipFolder())
  result["error_pack_path"] = toJson(a1)
  result["error_pack_original_path"] = toJson(a2)

proc notifyImportFailed(self: DefaultImportContext, failure: ImportFailure, manifest: PackManifest, report: PackReport, path: string) {.impl: "defaultimportcontext_notifyImportFailed".} =
  var title = if manifest == nil: Util.getFileName(self.importPath) else: manifest.getName()
  if title.len == 0:
    title = I18n.get("manifestvalidation.unkown.packtitle")
  case int32(failure)
  of 0:
    self.pushToast(title, "content.import.failed", "content.import.failed.subtitle", self.generateErrorToastData(nil, path, self.importPath))
  of 1:
    self.pushToast(title, "content.import.failed", "content.import.failed.subtitle_duplicate", self.generateToastData(nil))
  of 2:
    self.pushToast(title, "content.import.failed", "content.import.failed.subtitle_malformed_zip", self.generateErrorToastData(nil, path, self.importPath))
  of 3:
    self.pushToast(title, "content.import.failed", "Content in this world is not supported by Minecraft: Education Edition.", self.generateToastData(nil))
  of 4:
    self.pushToast(title, "content.import.failed", "content.import.failed.subtitle", self.generateErrorToastData(nil, path, self.importPath))

  else:
    discard
