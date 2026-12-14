import api

proc construct(self: GameServerConnectProgressHandler, callback: proc () {.closure, raises: [].}) {.impl: "gameserverconnectprogresshandler_construct".} =
  self.kind = 1
  self.loadingBarShown = false
  self.started = false
  self.onStartCallback = callback

proc destruct(self: GameServerConnectProgressHandler) {.impl: "gameserverconnectprogresshandler_destruct".} =
  discard

proc onStart(self: GameServerConnectProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "gameserverconnectprogresshandler_onStart".} =
  self.onStartCallback()
  self.started = true

proc tick(self: GameServerConnectProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "gameserverconnectprogresshandler_tick".} =
  discard

proc onCancel(self: GameServerConnectProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "gameserverconnectprogresshandler_onCancel".} =
  discard

proc onExit(self: GameServerConnectProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "gameserverconnectprogresshandler_onExit".} =
  discard

proc getLoadingState(self: GameServerConnectProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "gameserverconnectprogresshandler_getLoadingState".} =
  if self.started: LoadingState(0x10) else: LoadingState(0)

proc getProgressMessage(self: GameServerConnectProgressHandler, minecraftScreenModel: MinecraftScreenModel): string {.impl: "gameserverconnectprogresshandler_getProgressMessage".} =
  ""

proc getTitleText(self: GameServerConnectProgressHandler): string {.impl: "gameserverconnectprogresshandler_getTitleText".} =
  "progressScreen.message.locating"
