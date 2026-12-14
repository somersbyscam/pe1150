import api

proc construct(self: ResourcePackProgressHandler) {.impl: "resourcepackprogresshandler_construct".} =
  self.kind = 2
  self.unk9 = false
  self.unkc = ""
  self.progress = 0
  self.message = ""
  self.state = LoadingState(0x100)
  self.loadingBarShown = false

proc onStart(self: ResourcePackProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "resourcepackprogresshandler_onStart".} =
  self.loadingBarShown = false

proc tick(self: ResourcePackProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "resourcepackprogresshandler_tick".} =
  let state = minecraftScreenModel.getResourcePackDownloadingState()
  self.state = LoadingState(state)
  self.unk9 = state == 0x10
  if not self.loadingBarShown:
    self.loadingBarShown = state == 0x200
  elif state == 0x10:
    self.loadingBarShown = true
  else:
    self.unkc = minecraftScreenModel.getResourcePackProgress()
    self.progress = minecraftScreenModel.getResourcePackDownloadingProgress(self.message) * 100.0'f32

proc onCancel(self: ResourcePackProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "resourcepackprogresshandler_onCancel".} =
  discard

proc onExit(self: ResourcePackProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "resourcepackprogresshandler_onExit".} =
  discard

proc getLoadingState(self: ResourcePackProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "resourcepackprogresshandler_getLoadingState".} =
  self.state

proc getProgressMessage(self: ResourcePackProgressHandler, minecraftScreenModel: MinecraftScreenModel): string {.impl: "resourcepackprogresshandler_getProgressMessage".} =
  if not self.loadingBarShown:
    return ""
  self.message

proc getLoadingProgress(self: ResourcePackProgressHandler, minecraftScreenModel: MinecraftScreenModel): float32 {.impl: "resourcepackprogresshandler_getLoadingProgress".} =
  self.progress

proc getTitleText(self: ResourcePackProgressHandler): string {.impl: "resourcepackprogresshandler_getTitleText".} =
  if not self.unk9 and self.loadingBarShown:
    return I18n.get("progressScreen.title.downloading", @[self.unkc])
  "progressScreen.title.applyingPacks"

proc destruct(self: ResourcePackProgressHandler) {.impl: "resourcepackprogresshandler_destruct".} =
  discard
