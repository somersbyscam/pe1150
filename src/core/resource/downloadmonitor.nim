import api

proc destruct(self: var DownloadMonitor) {.impl: "downloadmonitor_destruct".} =
  discard

proc construct(self: var DownloadMonitor, a0: var ContentCatalogService, a1: MinecraftEventing, a2: ResourcePackRepository, a3: ResourcePackManager, a4: var WorldTemplateManager, a5: var ToastManager, a6: SoundEngine, a7: var ExternalContentManager) {.impl: "downloadmonitor_construct".} =
  self.contentCatalogService = addr a0
  self.externalContentManager = addr a7
  self.repository = a2
  self.resourcePackManager = a3
  self.worldTemplateManager = addr a4
  self.eventing = a1
  self.toastManager = addr a5
  self.soundEngine = a6
  self.tempPath = AppPlatform.singleton().getTempPath() & "/DownloadTemp/"
  self.unk28 = 5000
  self.unk2c = low(int32)
  self.unk30 = false
  self.unk31 = true
  self.unk34 = 2000
  self.unk38 = low(int32)
  self.unk3c = false
  self.unk3d = true
  self.unk40 = false
  self.downloaders = @[]
  self.finishedIds = @[]
  self.downloadCallbacks = @[]
  self.history = initHashMap[string, DownloadMonitorDownloadHistory](10)

  discard McFile.createFolder(self.tempPath)

proc downloaderIndex(self: DownloadMonitor, id: string): int =
  for i in 0 ..< self.downloaders.len:
    if self.downloaders[i].getId() == id:
      return i
  -1

proc update(self: var DownloadMonitor) {.impl: "downloadmonitor_update".} =
  for id in self.finishedIds:
    let i = self.downloaderIndex(id)
    if i >= 0:
      self.downloaders.delete(i)
  self.finishedIds.setLen(0)
  for downloader in self.downloaders:
    FileDownloadManager(downloader).update()
  self.tryAutoResumeDownload()

proc removeDownloaderById(self: var DownloadMonitor, id: string) {.impl: "downloadmonitor_removeDownloaderById".} =
  let i = self.downloaderIndex(id)
  if i >= 0:
    self.downloaders.delete(i)

proc tryAutoResumeDownload(self: var DownloadMonitor) {.impl: "downloadmonitor_tryAutoResumeDownload".} =
  let now = getTimeMs()
  if self.unk31:
    if not self.unk30 and self.unk28 +% self.unk2c <= now:
      self.unk2c = now
      self.unk30 = true
      if self.downloaders.len == 0 and AppPlatform.singleton().isNetworkEnabled(false):
        self.unk30 = false
        self.unk31 = false
        self.unk2c = low(int32)
        discard McFile.forEachIn(self.tempPath, false, proc (path: string, stat: pointer) {.closure, raises: [].} =

          if Util.getExtension(path) == "partial":
            discard Util.getFileName(path)

        )
      else:
        self.unk30 = false
    return
  let later = getTimeMs()
  if not self.unk3d or self.unk3c or self.unk34 +% self.unk38 > later:
    return
  self.unk38 = later
  self.unk3c = false
  if AppPlatform.singleton().isNetworkEnabled(false):
    if self.unk40:
      self.unk40 = false
      self.unk31 = true
  else:
    self.unk40 = true

proc searchForContentIds(self: var DownloadMonitor, identities: seq[PackIdVersion], callback: proc (a0: seq[string]) {.closure, raises: [].}) {.impl: "downloadmonitor_searchForContentIds".} = todo()

proc checkStorageRequirements(self: var DownloadMonitor, ids: seq[string], callback: proc (a0: bool, a1: uint64, a2: seq[string]) {.closure, raises: [].}) {.impl: "downloadmonitor_checkStorageRequirements".} = todo()

proc beginDownload(self: var DownloadMonitor, ids: seq[string], a1: bool) {.impl: "downloadmonitor_beginDownload".} = todo()

proc getDownloaderById(self: DownloadMonitor, id: string): PackDownloader {.impl: "downloadmonitor_getDownloaderById".} =
  for downloader in self.downloaders:
    if downloader.getId() == id:
      return downloader
  nil

proc getContentDetails(self: var DownloadMonitor, id: string, callback: proc (a0: string, a1: string, a2: string, a3: seq[PackIdVersion], a4: bool) {.closure, raises: [].}) {.impl: "downloadmonitor_getContentDetails".} = todo()

proc cancelDownload(self: var DownloadMonitor, ids: seq[string]) {.impl: "downloadmonitor_cancelDownload".} =
  for id in ids:
    let i = self.downloaderIndex(id)
    if i >= 0 and self.downloaders[i] != nil:

      self.downloaders[i].cancelDownload()
      let again = self.downloaderIndex(id)
      if again >= 0:
        self.downloaders.delete(again)

proc addDownloadCallback(self: var DownloadMonitor, alive: ref bool, callback: proc (a0: DownloadState) {.closure, raises: [].}) {.impl: "downloadmonitor_addDownloadCallback".} =
  self.downloadCallbacks.add DownloadMonitorDownloadCallback(alive: alive, callback: callback)

proc getDownloadSize(self: DownloadMonitor, ids: seq[string]): uint64 {.impl: "downloadmonitor_getDownloadSize".} =
  for id in ids:
    if self.history.contains(id):
      result += self.history.getOrDefault(id).size

proc getDownloadedBytes(self: DownloadMonitor, ids: seq[string]): int64 {.impl: "downloadmonitor_getDownloadedBytes".} =
  for id in ids:
    let i = self.downloaderIndex(id)
    if i >= 0 and self.downloaders[i] != nil:
      result += int64(self.downloaders[i].getDownloadSize())

proc getDownloadProgress(self: DownloadMonitor, ids: seq[string]): float32 {.impl: "downloadmonitor_getDownloadProgress".} =
  result = 1.0'f32
  for id in ids:
    let i = self.downloaderIndex(id)
    if i >= 0 and self.downloaders[i] != nil:
      result = result * self.downloaders[i].getDownloadProgress()

proc areAnyDownloadsActive(self: DownloadMonitor): bool {.impl: "downloadmonitor_areAnyDownloadsActive".} =
  self.downloaders.len != 0

proc isDownloadActiveForAny(self: DownloadMonitor, ids: seq[string]): bool {.impl: "downloadmonitor_isDownloadActiveForAny".} =
  for id in ids:
    let i = self.downloaderIndex(id)
    if i >= 0 and self.downloaders[i] != nil:
      return true
  false

proc hasDownloadFailedForAny(self: DownloadMonitor, ids: seq[string]): bool {.impl: "downloadmonitor_hasDownloadFailedForAny".} =
  for id in ids:
    if self.history.contains(id) and self.history.getOrDefault(id).failed:
      return true
  false

proc construct(self: var DownloadMonitorCachedContentDetails, other: DownloadMonitorCachedContentDetails) {.impl: "downloadmonitor_constructV2".} =
  self = other
