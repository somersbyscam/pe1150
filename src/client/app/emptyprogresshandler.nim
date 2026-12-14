import api

proc destruct(self: EmptyProgressHandler) {.impl: "emptyprogresshandler_destruct".} =
  discard

proc onStart(self: EmptyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "emptyprogresshandler_onStart".} =
  discard

proc tick(self: EmptyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "emptyprogresshandler_tick".} =
  discard

proc onCancel(self: EmptyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "emptyprogresshandler_onCancel".} =
  discard

proc onExit(self: EmptyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "emptyprogresshandler_onExit".} =
  discard

proc getLoadingState(self: EmptyProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "emptyprogresshandler_getLoadingState".} =
  LoadingState(0)

proc getProgressMessage(self: EmptyProgressHandler, minecraftScreenModel: MinecraftScreenModel): string {.impl: "emptyprogresshandler_getProgressMessage".} =
  ""
