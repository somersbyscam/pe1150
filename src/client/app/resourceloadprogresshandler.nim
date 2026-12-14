import api

proc construct(self: ResourceLoadProgressHandler) {.impl: "resourceloadprogresshandler_construct".} =
  self.kind = 5
  self.loadingBarShown = false

proc destruct(self: ResourceLoadProgressHandler) {.impl: "resourceloadprogresshandler_destruct".} =
  discard

proc getLoadingState(self: ResourceLoadProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "resourceloadprogresshandler_getLoadingState".} =
  if minecraftScreenModel.isResourceLoadingFinished():
    return LoadingState(0x10)
  LoadingState(0x800)

proc getProgressMessage(self: ResourceLoadProgressHandler, minecraftScreenModel: MinecraftScreenModel): string {.impl: "resourceloadprogresshandler_getProgressMessage".} =
  if int32(self.getLoadingState(minecraftScreenModel)) == 0x800:
    return I18n.get("progressScreen.message.resourceLoading")
  I18n.get("progressScreen.message.done")

proc getTitleText(self: ResourceLoadProgressHandler): string {.impl: "resourceloadprogresshandler_getTitleText".} =
  "progressScreen.generating"
