import api

proc construct(self: FileCopyProgressHandler, a0: string, resourceLocation: ResourceLocation, a2: bool, a3: string, a4: bool, a5: proc (a0: bool) {.closure, raises: [].}) {.impl: "filecopyprogresshandler_construct".} =
  self.kind = 3
  self.loadingBarShown = false
  self.unkc = a0
  self.location = resourceLocation
  self.unk1c = a2
  self.unk20 = a3
  self.unk24 = a4
  self.finished = false
  self.succeeded = false
  self.alive = FileCopyProgressHandlerAlive()
  self.alive.flag = false
  self.callback = a5

proc destruct(self: FileCopyProgressHandler) {.impl: "filecopyprogresshandler_destruct".} =
  self.alive = nil

proc onStart(self: FileCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "filecopyprogresshandler_onStart".} =
  let handler {.cursor.} = self
  let alive = weak(self.alive)

  PackMover.copyPack(self.location, self.unk1c, self.unk20, self.unk24, nil,
    proc (ok: bool) {.closure, raises: [].} =
      if alive.lock() != nil:
        handler.succeeded = ok
        handler.finished = true)

proc tick(self: FileCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "filecopyprogresshandler_tick".} =
  if self.finished:
    if self.callback != nil:
      self.callback(self.succeeded)
    minecraftScreenModel.leaveScreen()

proc onCancel(self: FileCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "filecopyprogresshandler_onCancel".} =
  discard

proc onExit(self: FileCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "filecopyprogresshandler_onExit".} =
  discard

proc getLoadingState(self: FileCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "filecopyprogresshandler_getLoadingState".} =
  LoadingState(0x100)

proc getProgressMessage(self: FileCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel): string {.impl: "filecopyprogresshandler_getProgressMessage".} =
  ""

proc getTitleText(self: FileCopyProgressHandler): string {.impl: "filecopyprogresshandler_getTitleText".} =
  self.unkc
