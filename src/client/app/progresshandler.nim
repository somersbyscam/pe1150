import api

proc getLoadingProgress(self: ProgressHandler, minecraftScreenModel: MinecraftScreenModel): float32 {.impl: "progresshandler_getLoadingProgress".} =
  minecraftScreenModel.getLoadingProgress()

proc showLoadingBar(self: ProgressHandler): bool {.impl: "progresshandler_showLoadingBar".} =
  self.loadingBarShown

proc destruct(self: ProgressHandler) {.impl: "progresshandler_destruct".} =
  discard

proc getTitleText(self: ProgressHandler): string {.impl: "progresshandler_getTitleText".} =
  "EMPTY"
