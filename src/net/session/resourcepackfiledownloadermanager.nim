import api

proc construct(self: ResourcePackFileDownloaderManager, sender: PacketSender, id: NetworkIdentifier) {.impl: "resourcepackfiledownloadermanager_construct".} =
  self.sender = sender
  self.id = id
  self.unk14 = ""
  self.unk18 = ""
  self.downloadDir = ""
  self.zipPath = ""
  self.deleteFiles = true
  self.chunkManager = initUploadChunkManager()
  self.completionCallback = nil
  self.progressCallback = nil
  self.pendingTasks.constructQueue()
  self.lastChunk = initUploadChunkInfo(-1, 0xffffffffffffffff'u64, 0)
  self.downloadDir = AppPlatform.singleton().getTempPath() & "/" & ResourcePackRepository.RESOURCE_PACK_DOWNLOAD_CACHE_PATH

proc destruct(self: ResourcePackFileDownloaderManager) {.impl: "resourcepackfiledownloadermanager_destruct".} =
  if self.unk18.len != 0 and self.unk14.len != 0 and self.deleteFiles:
    discard McFile.deleteDirectory(self.downloadDir, true)
    if McFile.exists(self.zipPath):
      discard McFile.deleteEmptyDirectory(self.zipPath)

proc isInitialized(self: ResourcePackFileDownloaderManager): bool {.impl: "resourcepackfiledownloadermanager_isInitialized".} =
  self.unk18.len != 0 and self.unk14.len != 0

proc cancel(self: ResourcePackFileDownloaderManager) {.impl: "resourcepackfiledownloadermanager_cancel".} =
  self.unk18 = ""
  self.unk14 = ""
  self.chunkManager.reset()
  completionCallback(self, false, "")

proc completionCallback(self: ResourcePackFileDownloaderManager, success: bool, a1: string) {.impl: "resourcepackfiledownloadermanager_completionCallback".} =
  if self.completionCallback != nil:
    (self.completionCallback)(success, a1)

proc update(self: ResourcePackFileDownloaderManager) {.impl: "resourcepackfiledownloadermanager_update".} =
  var task: proc () {.closure, raises: [].}
  while pop[proc () {.closure, raises: [].}](self.pendingTasks, task):
    task()

proc downloadFile(self: ResourcePackFileDownloaderManager, a0: string, a1: uint32, a2: int32, a3: uint64, a4: string) {.impl: "resourcepackfiledownloadermanager_downloadFile".} =
  if self.unk18.len != 0 and self.unk14.len != 0:
    if self.unk14 == a0 and self.unk18 == a4:
      self.requestNextChunk()
      return
    self.unk18 = ""
    self.unk14 = ""
    self.chunkManager.reset()
    completionCallback(self, false, "")
    return
  self.unk14 = a0
  self.unk18 = a4
  if not McFile.createFolder(self.downloadDir):
    self.unk18 = ""
    self.unk14 = ""
    self.chunkManager.reset()
    completionCallback(self, false, "")
    return
  self.zipPath = Util.format("%s/%s.zip", [fmtArg(self.downloadDir), fmtArg(self.unk14)])
  self.chunkManager.reset(a3, a1)
  discard McFile.createFile(self.zipPath)
  self.requestNextChunk()

proc requestNextChunk(self: ResourcePackFileDownloaderManager) {.impl: "resourcepackfiledownloadermanager_requestNextChunk".} =
  if self.unk18.len == 0 or self.unk14.len == 0:
    return
  let missing = self.chunkManager.getMissingChunks()
  if missing.len == 0:
    if CryptoUtils.getFileChecksum(self.zipPath) == self.unk18:
      var error = ""
      let ok = self.unzipContent(self.zipPath, error)
      completionCallback(self, ok, error)
    else:
      self.unk18 = ""
      self.unk14 = ""
      self.chunkManager.reset()
      completionCallback(self, false, "")
    return
  let next = missing[0]
  if self.lastChunk == next:
    let previous = self.attempts
    self.attempts = previous +% 1
    if previous >= 3:
      self.unk18 = ""
      self.unk14 = ""
      self.chunkManager.reset()
      completionCallback(self, false, "")
  else:
    self.attempts = 1
  self.requestChunk(next.index)

proc chunkReceived(self: ResourcePackFileDownloaderManager, info: UploadChunkInfo, data: seq[uint8]) {.impl: "resourcepackfiledownloadermanager_chunkReceived".} =
  if self.unk18.len != 0 and self.unk14.len != 0:
    let owner = weak(self)

    let task = proc (): bool {.closure, raises: [].} =
      let manager = owner.lock()
      if manager != nil:
        let ok = McFile.writeFileData(manager.zipPath, info.startByte, uint64(data.len), data, "a+b")
        let next = proc () {.closure, raises: [].} =
          let target = owner.lock()
          if target != nil:
            if ok:
              target.chunkManager.confirmChunkReceived(info)
              if target.progressCallback != nil:
                (target.progressCallback)(target.chunkManager.getProgress())
            target.requestNextChunk()

        push[proc () {.closure, raises: [].}](manager.pendingTasks, next)
      true
    TaskGroup.DISK.queue(task, nil, 1, -1)

proc requestChunk(self: ResourcePackFileDownloaderManager, index: int32) {.impl: "resourcepackfiledownloadermanager_requestChunk".} =
  let packet = ResourcePackChunkRequestPacket()
  packet.unk4 = 2
  packet.unk8 = 1
  packet.packId = self.unk14
  packet.chunkIndex = uint32(index)
  packet.unk8 = 0
  self.sender.send(self.id, packet)

proc unzipContent(self: ResourcePackFileDownloaderManager, a0: string, a1: var string): bool {.impl: "resourcepackfiledownloadermanager_unzipContent".} =
  let progress = newZipUtilsZipProgress()
  var settings = initZipUtilsUnzipSettings()
  settings.unk30 = true
  a1 = Util.format("%s/%s", [fmtArg(self.downloadDir), fmtArg(self.unk14)])
  if McFile.createFolder(a1):
    if ZipUtils.unzip(a0, a1, progress, settings) == 0:
      return true
  if McFile.exists(a0):
    discard McFile.deleteFile(a0)
  false

proc getDownloadedBytes(self: ResourcePackFileDownloaderManager): int64 {.impl: "resourcepackfiledownloadermanager_getDownloadedBytes".} =
  if self.unk18.len == 0 or self.unk14.len == 0:
    return 0
  self.chunkManager.getDownloadedBytes()

proc getProgress(self: ResourcePackFileDownloaderManager): float32 {.impl: "resourcepackfiledownloadermanager_getProgress".} =
  if self.unk18.len == 0 or self.unk14.len == 0:
    return 0'f32
  self.chunkManager.getProgress()

proc deleteFilesOnDestruction(self: ResourcePackFileDownloaderManager, value: bool) {.impl: "resourcepackfiledownloadermanager_deleteFilesOnDestruction".} =
  self.deleteFiles = value

proc addCompletionCallback(self: ResourcePackFileDownloaderManager, callback: proc (a0: bool, a1: string) {.closure, raises: [].}) {.impl: "resourcepackfiledownloadermanager_addCompletionCallback".} =
  self.completionCallback = callback

proc addProgressCallback(self: ResourcePackFileDownloaderManager, callback: proc (a0: float32) {.closure, raises: [].}) {.impl: "resourcepackfiledownloadermanager_addProgressCallback".} =
  self.progressCallback = callback

proc confirmChunkReceived(self: ResourcePackFileDownloaderManager, info: UploadChunkInfo) {.impl: "resourcepackfiledownloadermanager_confirmChunkReceived".} =
  self.chunkManager.confirmChunkReceived(info)
  if self.progressCallback != nil:
    (self.progressCallback)(self.chunkManager.getProgress())
