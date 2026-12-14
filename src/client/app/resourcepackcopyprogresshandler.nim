import api
import core/resource/coreresourceutil

proc construct(self: ResourcePackCopyProgressHandler, a0: string, a1: proc () {.closure, raises: [].}) {.impl: "resourcepackcopyprogresshandler_construct".} =
  self.kind = 3
  self.loadingBarShown = false
  self.unkc = a0
  self.copyDone = nil
  self.callback = a1
  self.loadingBarShown = false

proc destruct(self: ResourcePackCopyProgressHandler) {.impl: "resourcepackcopyprogresshandler_destruct".} =
  discard

proc copyMissingPacks(dest: string, packs: seq[ResourcePack], known: var seq[ResourcePack]) =
  let resourceDir = dest & "resource_packs/"
  let behaviorDir = dest & "behavior_packs/"
  for pack in packs:
    if cast[uint32](int32(pack.category) - 1) < 2'u32:
      continue
    var found = false
    for other in known:
      if pack.getPackId() == other.getPackId() and pack.getVersion() == other.getVersion():
        found = true
        break
    if found:
      continue
    let targetDir = if int32(pack.getManifest().getPackType()) == 1: resourceDir else: behaviorDir
    let fullPath = pack.getResourceLocation().getFullPath()
    if pack.isZipped():
      let name = Util.getFileName(fullPath)
      let target = McFile.getUniqueFilePathForFile(targetDir & name & ".zip")
      discard McFile.copyFile(fullPath, target)
    else:
      let target = McFile.getUniqueFilePathForDirectory(targetDir & pack.getFolderName())
      discard McFile.copyDirectory(fullPath, target)
    known.add pack

proc onStart(self: ResourcePackCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "resourcepackcopyprogresshandler_onStart".} =
  let levelPath = McFile.cleanPath(minecraftScreenModel.getLevelBasePath() & "/" & self.unkc)
  let resourceFile = levelPath & "/world_resource_packs.json"
  let behaviorFile = levelPath & "/world_behavior_packs.json"

  let resourceStream = openTextInput(resourceFile, 0x18)
  let behaviorStream = openTextInput(behaviorFile, 0x18)
  let dest = minecraftScreenModel.getLevelBasePath() & "/" & self.unkc & "/"
  let resourcePacks = ResourcePackStack.deserialize(resourceStream, minecraftScreenModel.getResourcePackRepository()).getStack()
  let behaviorPacks = ResourcePackStack.deserialize(behaviorStream, minecraftScreenModel.getResourcePackRepository()).getStack()
  let worldPacks = minecraftScreenModel.getResourcePackRepository().getPacksByResourceLocation(PackOrigin(2))

  let done = new(StdPromise[bool])
  construct[bool](done[])
  self.copyDone = getFuture[bool](done[])
  TaskGroup.DISK.queue(proc (): bool {.closure, raises: [].} =
    if not McFile.exists(dest):
      discard McFile.createFolder(dest)
    var known = worldPacks
    copyMissingPacks(dest, resourcePacks, known)
    copyMissingPacks(dest, behaviorPacks, known)
    setValue[bool](done[], true)
    true, nil, 1'i32, -1'i32)

proc tick(self: ResourcePackCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "resourcepackcopyprogresshandler_tick".} =
  if waitFor[bool](self.copyDone, 0) == 0:
    minecraftScreenModel.leaveScreen()
    if self.callback != nil:
      self.callback()
    else:
      minecraftScreenModel.leaveScreen()

proc onCancel(self: ResourcePackCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "resourcepackcopyprogresshandler_onCancel".} =
  discard

proc onExit(self: ResourcePackCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "resourcepackcopyprogresshandler_onExit".} =
  discard

proc getLoadingState(self: ResourcePackCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "resourcepackcopyprogresshandler_getLoadingState".} =
  LoadingState(0x100)

proc getProgressMessage(self: ResourcePackCopyProgressHandler, minecraftScreenModel: MinecraftScreenModel): string {.impl: "resourcepackcopyprogresshandler_getProgressMessage".} =
  ""

proc getTitleText(self: ResourcePackCopyProgressHandler): string {.impl: "resourcepackcopyprogresshandler_getTitleText".} =
  I18n.get("progressScreen.message.copyingPacks")
