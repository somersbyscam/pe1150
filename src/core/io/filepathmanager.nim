import api

proc construct(self: var FilePathManager, rootPath: string, a1: bool) {.impl: "filepathmanager_construct".} =
  self = FilePathManager(rootPath: rootPath, unk18: a1)

proc setRootPath(self: var FilePathManager, path: string) {.impl: "filepathmanager_setRootPath".} =
  self.rootPath = path

proc destruct(self: var FilePathManager) {.impl: "filepathmanager_destruct".} =
  discard

proc getRootPath(self: FilePathManager): string {.impl: "filepathmanager_getRootPath".} =
  self.rootPath

proc setPackagePath(self: var FilePathManager, path: string) {.impl: "filepathmanager_setPackagePath".} =
  self.packagePath = path

proc setDataUrl(self: var FilePathManager, url: string) {.impl: "filepathmanager_setDataUrl".} =
  self.dataUrl = url

proc setExternalFilePath(self: var FilePathManager, path: string) {.impl: "filepathmanager_setExternalFilePath".} =
  self.externalFilePath = path

proc setTemporaryFilePath(self: var FilePathManager, path: string) {.impl: "filepathmanager_setTemporaryFilePath".} =
  self.temporaryFilePath = path

proc setSettingsPath(self: var FilePathManager, path: string) {.impl: "filepathmanager_setSettingsPath".} =
  self.settingsPath = path

proc getHomePath(self: FilePathManager): string {.impl: "filepathmanager_getHomePath".} =
  self.rootPath & FilePathManager.HOME_DIR

proc getSettingsPath(self: FilePathManager): string {.impl: "filepathmanager_getSettingsPath".} =
  self.settingsPath

proc getWorldsPath(self: FilePathManager): string {.impl: "filepathmanager_getWorldsPath".} =
  if self.unk18:
    FilePathManager.REALM_WORLDS_DIR
  else:
    self.rootPath & FilePathManager.HOME_DIR & FilePathManager.WORLDS_DIR

proc getResourcePacksPath(self: FilePathManager): string {.impl: "filepathmanager_getResourcePacksPath".} =
  self.dataUrl & FilePathManager.RESOURCE_PACKS_DIR

proc getLevelArchivePath(self: FilePathManager): string {.impl: "filepathmanager_getLevelArchivePath".} =
  self.rootPath & FilePathManager.HOME_DIR & FilePathManager.ARCHIVE_DIR

proc getPackagePath(self: FilePathManager): string {.impl: "filepathmanager_getPackagePath".} =
  self.packagePath

proc getDataUrl(self: FilePathManager): string {.impl: "filepathmanager_getDataUrl".} =
  self.dataUrl

proc getExternalFilePath(self: FilePathManager): string {.impl: "filepathmanager_getExternalFilePath".} =
  self.externalFilePath

proc getUserDataPath(self: FilePathManager): string {.impl: "filepathmanager_getUserDataPath".} =
  if self.unk18:
    ""
  else:
    self.rootPath & FilePathManager.HOME_DIR

proc getTemporaryFilePath(self: FilePathManager): string {.impl: "filepathmanager_getTemporaryFilePath".} =
  self.temporaryFilePath
