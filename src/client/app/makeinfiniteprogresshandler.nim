import api
import game/world/worldcorehelpers

proc construct(self: MakeInfiniteProgressHandler, levelSummary: LevelSummary, storageVersion: StorageVersion, a2: proc () {.closure, raises: [].}) {.impl: "makeinfiniteprogresshandler_construct".} =
  self.kind = 0xc
  self.loadingBarShown = false
  self.stage = 0
  self.levelSummary = levelSummary
  self.storageVersion = storageVersion
  self.pending = initHashSetStd[ChunkPos](10)
  self.area = ChunkGridArea()
  self.chunkStorage = nil
  self.levelStorage = nil
  self.done = false
  self.callback = a2
  self.progress = 0'f32
  self.messages = ["menu.convertingLevel", "menu.makingBackup", "menu.saving"]
  self.loadingBarShown = true

proc destruct(self: MakeInfiniteProgressHandler) {.impl: "makeinfiniteprogresshandler_destruct".} =
  self.callback = nil
  if self.levelStorage != nil:
    self.levelStorage.destruct()
  self.levelStorage = nil
  if self.chunkStorage != nil:
    self.chunkStorage.destruct()
  self.chunkStorage = nil
  gridClear(self.area)
  self.area.add = nil
  self.area.generate = nil
  self.area.destroy = nil
  self.pending.clear()

proc openLegacyStorage(self: MakeInfiniteProgressHandler, model: MinecraftScreenModel) =
  if int32(self.storageVersion) > 3:
    self.done = true
    return
  var key = ""
  discard model.getContentKey(self.levelSummary.unk34, key)
  let storage = model.getLevelSource().createLevelStorage(self.levelSummary.id, self.levelSummary.unk34, key)
  let oldStorage = self.levelStorage
  self.levelStorage = storage
  if oldStorage != nil:
    oldStorage.destruct()
  let empty = newEmptyChunkSource(nil)
  let chunks = self.levelStorage.createChunkStorage(empty, self.storageVersion)
  let oldChunks = self.chunkStorage
  self.chunkStorage = chunks
  if oldChunks != nil:
    oldChunks.destruct()
  var view = self.chunkStorage.getView(BlockPos(x: 0, y: 0, z: 0), BlockPos(x: 0xff, y: 0x80, z: 0xff),
    ChunkSourceLoadMode(1), false, nil)
  gridClear(self.area)
  self.area.destroy = view.destroy
  self.area.generate = view.generate
  self.area.add = view.add
  self.area.bounds = view.bounds
  self.area.circle = view.circle
  self.area.chunks = move(view.chunks)
  self.area.newChunks = move(view.newChunks)
  let bounds = self.area.bounds
  var x = bounds.min.x
  var z = bounds.min.z
  var i = 0'i32
  while i != bounds.volume:
    self.pending.incl ChunkPos(x: x, z: z)
    inc i
    if x < bounds.max.x:
      x = x +% 1
    else:
      x = bounds.min.x
      if z >= bounds.max.z:
        z = bounds.min.z
      else:
        z = z +% 1
  self.stage = 1

proc onStart(self: MakeInfiniteProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "makeinfiniteprogresshandler_onStart".} =
  let self {.cursor.} = self
  let model {.cursor.} = minecraftScreenModel
  let task = proc (): bool {.closure, raises: [].} =
    model.makeBackupOfLevel(self.levelSummary)
    true
  let finish = proc () {.closure, raises: [].} =
    self.openLegacyStorage(model)
  TaskGroup.DISK.queue(task, finish, 1, -1)

proc tick(self: MakeInfiniteProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "makeinfiniteprogresshandler_tick".} =
  if self.stage != 2:
    if self.stage == 1:
      var node = self.pending.firstNode()
      while node != 0:
        let origin = initBlockPos(self.pending.nodeKey(node), 0)
        var y = 0'i32
        if origin.y > -1:
          y = origin.y
        if origin.y > 0xff:
          y = 0xff
        let bounds = self.area.bounds
        let chunk = self.area.chunks[(y div bounds.side - bounds.min.y) * bounds.area +
          (ashr(origin.z, 4) - bounds.min.z) * bounds.dim.x + (ashr(origin.x, 4) - bounds.min.x)]
        if int32(chunk.getState()) == 8:
          node = self.pending.delNode(node)
        else:
          node = self.pending.nextNode(node)
      var count = uint32(self.pending.len)
      if count == 0:
        for i in 0 ..< self.area.chunks.len:
          var chunk = self.area.chunks[i]
          self.chunkStorage.acquireDiscarded(chunk)
          if chunk != nil:
            chunk.destruct()
        gridClear(self.area)
        self.stage = 2
        count = uint32(self.pending.len)
      self.progress = (float32(-float64(count)) + 256.0'f32) * 0.00390625'f32
      return
    if not self.done:
      return
  TaskGroup.DISK.sync_DEPRECATED_ASK_TOMMO()
  let source = minecraftScreenModel.getLevelSource()
  let data = source.getLevelData(self.levelSummary.id)
  data.setStorageVersion(StorageVersion(SharedConstants.CurrentStorageVersion))
  data.setGenerator(GeneratorType(1))
  source.setLevelData(self.levelSummary.id, data)
  minecraftScreenModel.leaveScreen()
proc onCancel(self: MakeInfiniteProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "makeinfiniteprogresshandler_onCancel".} =
  discard

proc onExit(self: MakeInfiniteProgressHandler, minecraftScreenModel: MinecraftScreenModel) {.impl: "makeinfiniteprogresshandler_onExit".} =
  discard

proc getLoadingState(self: MakeInfiniteProgressHandler, minecraftScreenModel: MinecraftScreenModel): LoadingState {.impl: "makeinfiniteprogresshandler_getLoadingState".} =
  LoadingState(0x400)

proc getProgressMessage(self: MakeInfiniteProgressHandler, minecraftScreenModel: MinecraftScreenModel): string {.impl: "makeinfiniteprogresshandler_getProgressMessage".} =
  self.messages[self.stage]

proc getLoadingProgress(self: MakeInfiniteProgressHandler, minecraftScreenModel: MinecraftScreenModel): float32 {.impl: "makeinfiniteprogresshandler_getLoadingProgress".} =
  self.progress

proc getTitleText(self: MakeInfiniteProgressHandler): string {.impl: "makeinfiniteprogresshandler_getTitleText".} =
  ""
