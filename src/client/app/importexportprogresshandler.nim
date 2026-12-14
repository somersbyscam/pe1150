import api

proc construct(self: ImportExportProgressHandler, a0: string) {.impl: "importexportprogresshandler_construct".} =
  self.kind = 9
  self.unkc = a0
  self.loadingBarShown = true

proc destruct(self: ImportExportProgressHandler) {.impl: "importexportprogresshandler_destruct".} =
  discard

proc getLoadingState(self: ImportExportProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "importexportprogresshandler_getLoadingState".} =
  LoadingState(0x40)

proc getTitleText(self: ImportExportProgressHandler): string {.impl: "importexportprogresshandler_getTitleText".} =
  self.unkc

proc getLoadingProgress(self: ImportExportProgressHandler, minecraftScreenModel: MinecraftScreenModel): float32 {.impl: "importexportprogresshandler_getLoadingProgress".} =
  minecraftScreenModel.getLevelArchiver()[].getOperationPercentage()
