import api

proc construct(self: WorldGenerationProgressHandler, a0: bool, callback: proc () {.closure, raises: [].}) {.impl: "worldgenerationprogresshandler_construct".} =
  self.kind = 4
  self.loadingBarShown = false
  self.unk9 = a0
  self.onStartCallback = callback
  self.loadingBarShown = a0

proc destruct(self: WorldGenerationProgressHandler) {.impl: "worldgenerationprogresshandler_destruct".} =
  discard

proc onStart(self: WorldGenerationProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "worldgenerationprogresshandler_onStart".} =
  if self.onStartCallback != nil:
    self.onStartCallback()

proc tick(self: WorldGenerationProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "worldgenerationprogresshandler_tick".} =
  discard

proc onCancel(self: WorldGenerationProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "worldgenerationprogresshandler_onCancel".} =
  discard

proc onExit(self: WorldGenerationProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "worldgenerationprogresshandler_onExit".} =
  minecraftScreenModel.cancelJoinGame(self.getLoadingState(minecraftScreenModel))

proc getLoadingState(self: WorldGenerationProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "worldgenerationprogresshandler_getLoadingState".} =
  let state = minecraftScreenModel.getWorldLoadingState()
  if state == 0:
    if self.unk9:
      return LoadingState(2)
    return LoadingState(-0x7fffff80'i32)
  if state == 0x10:
    if minecraftScreenModel.isUPnPCompleted():
      return LoadingState(state)
    return LoadingState(2)
  LoadingState(state)

proc getProgressMessage(self: WorldGenerationProgressHandler, minecraftScreenModel: MinecraftScreenModel): string {.impl: "worldgenerationprogresshandler_getProgressMessage".} =
  let state = int32(self.getLoadingState(minecraftScreenModel))
  if state != 2:
    if state == 0x10:
      return I18n.get("progressScreen.message.done")
    if state != 4:
      return I18n.get("progressScreen.message.locating")
  I18n.get("progressScreen.message.building")

proc getTitleText(self: WorldGenerationProgressHandler): string {.impl: "worldgenerationprogresshandler_getTitleText".} =
  "progressScreen.generating"
