import api

proc construct(self: FileDownloadScreenController, model: MinecraftScreenModel, a1: string, a2: string) {.impl: "filedownloadscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a8 = a1
  self.unk1ac = a2
  self.unk1b0 = 0
  self.unk1b8 = 1
  self.setExitBehavior(ScreenExitBehavior(3))
  self.registerEventHandlers()
  self.registerBindings()

proc registerEventHandlers(self: FileDownloadScreenController) {.impl: "filedownloadscreencontroller_registerEventHandlers".} =
  discard

proc registerBindings(self: FileDownloadScreenController) {.impl: "filedownloadscreencontroller_registerBindings".} =
  discard

proc shouldShowWifiWarning(self: FileDownloadScreenController): bool {.impl: "filedownloadscreencontroller_shouldShowWifiWarning".} =
  false

proc canStartDownload(self: FileDownloadScreenController): bool {.impl: "filedownloadscreencontroller_canStartDownload".} =
  false

proc startDownload(self: FileDownloadScreenController) {.impl: "filedownloadscreencontroller_startDownload".} =
  discard

proc destruct(self: FileDownloadScreenController) {.impl: "filedownloadscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc tick(self: FileDownloadScreenController): uint32 {.impl: "filedownloadscreencontroller_tick".} =
  MinecraftScreenController_tick(self)

proc hasNetworkEnabled(self: FileDownloadScreenController): bool {.impl: "filedownloadscreencontroller_hasNetworkEnabled".} =
  false

proc getAdditionalScreenInfo(self: FileDownloadScreenController): string {.impl: "filedownloadscreencontroller_getAdditionalScreenInfo".} =
  " - realm_file_download"

proc getFileSize(self: FileDownloadScreenController): int32 {.impl: "filedownloadscreencontroller_getFileSize".} =
  0

proc getFileProgress(self: FileDownloadScreenController): float32 {.impl: "filedownloadscreencontroller_getFileProgress".} =
  0'f32

proc canCancelDownload(self: FileDownloadScreenController): bool {.impl: "filedownloadscreencontroller_canCancelDownload".} =
  false

proc isImporting(self: FileDownloadScreenController): bool {.impl: "filedownloadscreencontroller_isImporting".} =
  false

proc isDownloadDone(self: FileDownloadScreenController): bool {.impl: "filedownloadscreencontroller_isDownloadDone".} =
  false

proc isDownloadFailed(self: FileDownloadScreenController): bool {.impl: "filedownloadscreencontroller_isDownloadFailed".} =
  false

proc canStartPlay(self: FileDownloadScreenController): bool {.impl: "filedownloadscreencontroller_canStartPlay".} =
  false

proc getDownloadProgress(self: FileDownloadScreenController): int32 {.impl: "filedownloadscreencontroller_getDownloadProgress".} =
  0

proc getTitleLabel(self: FileDownloadScreenController): string {.impl: "filedownloadscreencontroller_getTitleLabel".} =
  ""
