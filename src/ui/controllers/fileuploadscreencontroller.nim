import api

proc construct(self: FileUploadScreenController, model: MinecraftScreenModel, a1: string, a2: string, a3: bool) {.impl: "fileuploadscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a8 = a1
  self.unk1ac = a2
  self.unk1b0 = a3
  self.unk1b4 = 0
  self.unk1bc = 1
  self.setExitBehavior(ScreenExitBehavior(3))
  self.registerEventHandlers()
  self.registerBindings()

proc registerEventHandlers(self: FileUploadScreenController) {.impl: "fileuploadscreencontroller_registerEventHandlers".} =
  discard

proc registerBindings(self: FileUploadScreenController) {.impl: "fileuploadscreencontroller_registerBindings".} =
  discard

proc shouldShowWifiWarning(self: FileUploadScreenController): bool {.impl: "fileuploadscreencontroller_shouldShowWifiWarning".} =
  false

proc canStartUpload(self: FileUploadScreenController): bool {.impl: "fileuploadscreencontroller_canStartUpload".} =
  false

proc startUpload(self: FileUploadScreenController) {.impl: "fileuploadscreencontroller_startUpload".} =
  discard

proc destruct(self: FileUploadScreenController) {.impl: "fileuploadscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc tick(self: FileUploadScreenController): uint32 {.impl: "fileuploadscreencontroller_tick".} =
  MinecraftScreenController_tick(self)

proc getFileSize(self: FileUploadScreenController): int32 {.impl: "fileuploadscreencontroller_getFileSize".} =
  0

proc getFileProgress(self: FileUploadScreenController): float32 {.impl: "fileuploadscreencontroller_getFileProgress".} =
  0'f32

proc hasNetworkEnabled(self: FileUploadScreenController): bool {.impl: "fileuploadscreencontroller_hasNetworkEnabled".} =
  false

proc getAdditionalScreenInfo(self: FileUploadScreenController): string {.impl: "fileuploadscreencontroller_getAdditionalScreenInfo".} =
  " - realm_file_upload"

proc canCancelUpload(self: FileUploadScreenController): bool {.impl: "fileuploadscreencontroller_canCancelUpload".} =
  false

proc isUploadDone(self: FileUploadScreenController): bool {.impl: "fileuploadscreencontroller_isUploadDone".} =
  false

proc isUploadFailed(self: FileUploadScreenController): bool {.impl: "fileuploadscreencontroller_isUploadFailed".} =
  false

proc canStartPlay(self: FileUploadScreenController): bool {.impl: "fileuploadscreencontroller_canStartPlay".} =
  false

proc getTitleLabel(self: FileUploadScreenController): string {.impl: "fileuploadscreencontroller_getTitleLabel".} =
  ""
