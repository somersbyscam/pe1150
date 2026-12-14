import std/strutils
import api
import game/components/componentstypes
import core/util/jsontext
import ui/controllers/controlbindings

proc construct(self: ManifestValidationScreenController, model: MinecraftScreenModel, manifestFactory: var PackManifestFactory, location: ResourceLocation, path: string, a4: bool, packItem: PackContentItem) {.impl: "manifestvalidationscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.location = location
  self.path = McFile.cleanPath(path)
  self.unk1b8 = ""
  self.clipboardText = ""
  self.unk1c0 = a4
  self.unk1c1 = false
  self.packItem = packItem
  self.manifestFactory = manifestFactory
  self.manifest = nil
  self.registerEventHandlers()
  self.registerBindings()
  self.unk1c1 = self.model.supportsClipboard()
  self.validate()

proc registerEventHandlers(self: ManifestValidationScreenController) {.impl: "manifestvalidationscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.delete_manifest")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    var data = ModalScreenData()
    data.title = "manifestvalidation.delete.confirm_title"
    data.message = "manifestvalidation.delete.confirm_body"
    data.firstButton = "manifestvalidation.delete.confirm_delete"
    data.secondButton = "manifestvalidation.delete.confirm_goBack"
    let w = weak(MinecraftScreenController(self))
    self.displayCustomModalPopup(data, proc (accepted: bool) {.closure, raises: [].} =
      if not accepted:
        return
      let controller = ManifestValidationScreenController(w.lock())
      if controller != nil:
        controller.delete()
        controller.model.leaveScreen())
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.copy_to_clipboard")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.setClipboard(self.clipboardText)
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.refresh_manifest")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.handleManifestRefresh()
    UiViewRequest(0))

proc registerBindings(self: ManifestValidationScreenController) {.impl: "manifestvalidationscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(bindingHash("#pack_type_label"), proc (): string {.closure, raises: [].} =
    self.getPackType(), bindAlways)
  self.bindString(bindingHash("#icon_path"), proc (): string {.closure, raises: [].} =
    self.getIconPath(), bindAlways)
  self.bindString(bindingHash("#icon_zip"), proc (): string {.closure, raises: [].} =
    self.getIconZip(), bindAlways)
  self.bindString(bindingHash("#icon_file_system"), proc (): string {.closure, raises: [].} =
    ResourceUtil.stringFromPath(ResourceFileSystem(self.getIconFileSystem())), bindAlways)
  self.bindBool(bindingHash("#clipboard_visible"), proc (): bool {.closure, raises: [].} =
    self.unk1c1, bindAlways)
  self.bindBool(bindingHash("#refresh_visible"), proc (): bool {.closure, raises: [].} =
    self.unk1c0, bindAlways)
  self.bindBool(bindingHash("#delete_visible"), proc (): bool {.closure, raises: [].} =
    self.unk1c0, bindAlways)
  self.bindString(bindingHash("#pack_header_title"), proc (): string {.closure, raises: [].} =
    self.getPackHeaderTitle(), bindAlways)
  self.bindString(bindingHash("#pack_header_description"), proc (): string {.closure, raises: [].} =
    self.getPackHeaderDescription(), bindAlways)
  self.bindString(bindingHash("#pack_header_size"), proc (): string {.closure, raises: [].} =
    self.getPackHeaderSize(), bindAlways)
  self.bindBool(bindingHash("#pack_header_size_visible"), proc (): bool {.closure, raises: [].} =
    self.unk1c0, bindAlways)
  self.bindString(bindingHash("#pack_id"), proc (): string {.closure, raises: [].} =
    self.getPackID(), bindAlways)
  self.bindString(bindingHash("#pack_version"), proc (): string {.closure, raises: [].} =
    self.getPackVersion(), bindAlways)
  self.bindString(bindingHash("#pack_path"), proc (): string {.closure, raises: [].} =
    self.path, bindAlways)
  self.bindString(bindingHash("#error_content_label"), proc (): string {.closure, raises: [].} =
    self.unk1b8, bindAlways)

proc validate(self: ManifestValidationScreenController) {.impl: "manifestvalidationscreencontroller_validate".} =
  let report = if self.packItem == nil: newPackReport() else: newPackReport(self.packItem.report)
  self.manifest = nil
  let entitlements = self.model.getEntitlementManager()
  self.manifest = self.manifestFactory.create(self.location, entitlements, report, initHashMap[string, string]())
  let accessReport = newPackReport()
  let strategy = PackAccessStrategy.createForResourceLocation(self.location, accessReport)
  if not accessReport.hasErrors():
    var text = ""
    if strategy.getAsset(PackManifestFactory.MANIFEST_LOG_PATH, text):
      var root = JsonValue(kind: jvNull)
      if jsonParse(text, root, true):
        let logged = newPackReport()
        logged.deserialize(root)
        report.merge(logged)
  if self.packItem != nil:
    let missing = PackDependencyManager.getMissingDependencyIdentities(self.packItem)
    for identity in missing:
      let params = @[identity.id.asString(), identity.version.asString()]
      report.warnings.add PackError(newPackDiscoveryError(PackParseErrorType(0x14), params))
    let legacy = self.packItem.manifest.getLegacyModuleDependencies()
    for dependency in legacy:
      let params = @[dependency.id, dependency.version]
      report.warnings.add PackError(newPackDiscoveryError(PackParseErrorType(0x14), params))
  var content = ""
  var clipboard = ""
  if report.wasUpgraded():
    content.add self.generateErrorContent(ManifestValidationScreenControllerIssueType(0), "manifestvalidation.info", PackError(newPackDiscoveryError(PackParseErrorType(0x18), @[])))
  if not report.hasErrors() and not report.hasWarnings():
    content.add self.colorLocString(ManifestValidationScreenControllerIssueType(0), "manifestvalidation.noerror")
    clipboard.add self.path
  else:
    clipboard.add self.path
    clipboard.add Util.NEW_LINE
    clipboard.add Util.NEW_LINE
    for error in report.getErrors():
      content.add self.generateErrorContent(ManifestValidationScreenControllerIssueType(1), "manifestvalidation.error", error)
      clipboard.add error.getLocErrorMessage()
      clipboard.add Util.NEW_LINE
      clipboard.add Util.NEW_LINE
    for warning in report.getWarnings():
      content.add self.generateErrorContent(ManifestValidationScreenControllerIssueType(2), "manifestvalidation.warning", warning)
      clipboard.add warning.getLocErrorMessage()
      clipboard.add Util.NEW_LINE
      clipboard.add Util.NEW_LINE
  self.unk1b8 = Util.stringTrim(content)
  self.clipboardText = clipboard

proc onTerminate(self: ManifestValidationScreenController) {.impl: "manifestvalidationscreencontroller_onTerminate".} =
  self.model.getResourcePackRepository().untrackInvalidPack(self.location)
  self.model.getResourcePackRepository().refreshPacks()
  ScreenController_onTerminate(self)

proc generateErrorContent(self: ManifestValidationScreenController, issueType: ManifestValidationScreenControllerIssueType, a1: string, error: PackError): string {.impl: "manifestvalidationscreencontroller_generateErrorContent".} =
  result = self.colorLocString(issueType, a1)
  result.add Util.NEW_LINE
  result.add error.getLocErrorMessage()
  result.add Util.NEW_LINE
  result.add Util.NEW_LINE

proc colorLocString(self: ManifestValidationScreenController, issueType: ManifestValidationScreenControllerIssueType, text: string): string {.impl: "manifestvalidationscreencontroller_colorLocString".} =
  var prefix = ""
  case int32(issueType)
  of 0: prefix = ManifestValidationScreenController.colorInfo
  of 2: prefix = ManifestValidationScreenController.colorWarning
  of 1: prefix = ManifestValidationScreenController.colorError
  else: return I18n.get(text)
  prefix & I18n.get(text) & ManifestValidationScreenController.colorReset

proc delete(self: ManifestValidationScreenController) {.impl: "manifestvalidationscreencontroller_delete".} =
  self.manifest = nil
  self.model.getResourcePackRepository().deletePack(self.location)

proc handleCopyToClipboard(self: ManifestValidationScreenController) {.impl: "manifestvalidationscreencontroller_handleCopyToClipboard".} =
  self.model.setClipboard(self.clipboardText)

proc handleManifestRefresh(self: ManifestValidationScreenController) {.impl: "manifestvalidationscreencontroller_handleManifestRefresh".} =
  if self.packItem != nil:
    PackManagerContentSource(self.packItem.source).repopulateReports(cast[ptr UIDefRepository](self.model.getUIDefRepo())[])
  self.validate()

proc getPackType(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getPackType".} =
  if self.manifest != nil:
    let packType = int32(self.manifest.getPackType())
    if packType == 3:
      return I18n.get("menu.worldtemplates")
    if packType == 2:
      return I18n.get("menu.behaviors")
    if packType == 1:
      return I18n.get("menu.resourcepacks")
  self.colorLocString(ManifestValidationScreenControllerIssueType(1), "manifestvalidation.unkown.packtype")

proc getIconPath(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getIconPath".} =
  if self.manifest != nil:
    let path = self.generateIconPath(self.manifest)
    if path.len != 0:
      return path
  ResourcePack.getDefaultBugItemIconPath()

proc generateIconPath(self: ManifestValidationScreenController, manifest: PackManifest): string {.impl: "manifestvalidationscreencontroller_generateIconPath".} =
  let icon = "pack_icon.png"
  let base = self.generateBaseIconPath(manifest)
  if int32(manifest.getManifestOrigin()) == 1:
    return Util.getFileName(base) & "/" & icon
  base & "/" & icon

proc getIconZip(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getIconZip".} =
  if self.manifest != nil and int32(self.manifest.getManifestOrigin()) == 1:
    let path = self.generateBaseIconPath(self.manifest)
    if path.len != 0:
      return path
  ""

proc generateBaseIconPath(self: ManifestValidationScreenController, manifest: PackManifest): string {.impl: "manifestvalidationscreencontroller_generateBaseIconPath".} =
  result = McFile.cleanPath(manifest.getLocation().getFullPath())
  if McFile.exists(result):
    let marker = "data/"
    let pos = result.find(marker)
    if pos != -1:
      result = result.substr(pos + marker.len)

proc getIconFileSystem(self: ManifestValidationScreenController): int32 {.impl: "manifestvalidationscreencontroller_getIconFileSystem".} =
  if self.manifest != nil:
    if int32(self.manifest.getPackOrigin()) == 1:
      return 1
    if int32(self.manifest.getManifestOrigin()) != 2:
      return 2
  int32(ResourcePack.getDefaultBugItemFileSystem())

proc getFileSystemFromOrigin(self: ManifestValidationScreenController, manifest: PackManifest): int32 {.impl: "manifestvalidationscreencontroller_getFileSystemFromOrigin".} =
  if int32(manifest.getPackOrigin()) == 1:
    return 1
  if int32(manifest.getManifestOrigin()) == 2:
    return 9
  2

proc getPackHeaderTitle(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getPackHeaderTitle".} =
  if self.manifest != nil:
    let name = self.manifest.getName()
    if name.len != 0:
      return name
  self.colorLocString(ManifestValidationScreenControllerIssueType(1), "manifestvalidation.unkown.packtitle")

proc getPackHeaderDescription(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getPackHeaderDescription".} =
  if self.manifest != nil:
    let description = self.manifest.getDescription()
    if description.len != 0:
      return description
  self.colorLocString(ManifestValidationScreenControllerIssueType(1), "manifestvalidation.unkown.packdescription")

proc getPackHeaderSize(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getPackHeaderSize".} =
  if self.manifest == nil:
    return Util.getFilesizeString(cast[uint64](McFile.getFileSize(self.path)))
  Util.getFilesizeString(self.manifest.getPackSize())

proc getPackID(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getPackID".} =
  var id = ""
  if self.manifest != nil:
    let text = self.manifest.getIdentity().id.asString()
    if text.len != 0:
      id = text
  if id.len == 0:
    id = self.colorLocString(ManifestValidationScreenControllerIssueType(1), "manifestvalidation.unkown.packid")
  elif MceUUID.fromString(id) == MceUUID.EMPTY:
    id = self.colorLocString(ManifestValidationScreenControllerIssueType(1), id)
  I18n.get("manifestvalidation.packid", @[id])

proc getPackVersion(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getPackVersion".} =
  var version = ""
  if self.manifest != nil:
    let identity = self.manifest.getIdentity()
    version = identity.version.asString()
    if not identity.version.isValid():
      version = self.colorLocString(ManifestValidationScreenControllerIssueType(2), version)
  if version.len == 0:
    version = self.colorLocString(ManifestValidationScreenControllerIssueType(1), "manifestvalidation.unkown.packversion")
  I18n.get("manifestvalidation.packversion", @[version])

proc getPackPath(self: ManifestValidationScreenController): string {.impl: "manifestvalidationscreencontroller_getPackPath".} =
  self.path

proc destruct(self: ManifestValidationScreenController) {.impl: "manifestvalidationscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)
