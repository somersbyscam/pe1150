import api

proc destruct(self: var StreamFileDownloaderDownloadInfo) {.impl: "streamfiledownloader_destruct".} =
  discard

proc construct(self: var StreamFileDownloaderDownloadInfo) {.impl: "streamfiledownloader_construct".} =
  self.name = ""
  self.unk4 = ""
  self.url = ""
  self.size = 0
  self.received = 0
  self.total = 0
  self.unk24 = false
  self.completed = false
  todo()

proc construct(self: var StreamFileDownloaderDownloadInfo, a0: string) {.impl: "streamfiledownloader_constructV2".} =
  self.name = a0
  self.unk4 = ""
  self.url = ""
  self.size = 0
  self.received = 0
  self.total = 0
  self.unk24 = false
  self.completed = false
  todo()

proc construct(self: StreamFileDownloader) {.impl: "streamfiledownloader_constructV3".} =
  construct(IFileChunkDownloader(self))
  self.downloadInfo = nil
  self.callbacks.constructQueue()

proc destruct(self: StreamFileDownloader) {.impl: "streamfiledownloader_destructV2".} =
  destruct[proc () {.closure, raises: [].}](self.callbacks)
  self.downloadInfo = nil

proc update(self: StreamFileDownloader) {.impl: "streamfiledownloader_update".} = todo()

proc tryReadStream(self: StreamFileDownloader, info: var StreamFileDownloaderDownloadInfo) {.impl: "streamfiledownloader_tryReadStream".} = todo()

proc initFileDownloader(self: StreamFileDownloader, a0: string, a1: string, fileInfo: FileInfo, size: uint64, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "streamfiledownloader_initFileDownloader".} =
  var info: ref StreamFileDownloaderDownloadInfo
  new(info)
  construct(info[], a0)
  self.downloadInfo = info
  self.downloadInfo.url = a1
  self.downloadInfo.size = size
  todo()
  callback(true)

proc downloadFile(self: StreamFileDownloader, dataCallback: proc (a0: seq[uint8], a1: uint64, a2: uint64, a3: proc (a0: uint64) {.closure, raises: [].}) {.closure, raises: [].}, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "streamfiledownloader_downloadFile".} =
  if self.downloadInfo == nil:
    callback(false)
  else:
    self.downloadStream(self.downloadInfo[], 0x100000, dataCallback, callback)

proc downloadStream(self: StreamFileDownloader, info: var StreamFileDownloaderDownloadInfo, a1: int32, dataCallback: proc (a0: seq[uint8], a1: uint64, a2: uint64, a3: proc (a0: uint64) {.closure, raises: [].}) {.closure, raises: [].}, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "streamfiledownloader_downloadStream".} = todo()

proc canCancelDownload(self: StreamFileDownloader): bool {.impl: "streamfiledownloader_canCancelDownload".} =
  let info = self.downloadInfo
  if info == nil:
    return false
  if info.total == info.received:
    return false
  not info.completed

proc cancelDownload(self: StreamFileDownloader) {.impl: "streamfiledownloader_cancelDownload".} =
  if self.canCancelDownload():
    self.downloadInfo = nil

proc getDownloadTotalSize(self: StreamFileDownloader): uint64 {.impl: "streamfiledownloader_getDownloadTotalSize".} =
  if self.downloadInfo != nil:
    self.downloadInfo.total
  else:
    0

proc getDownloadReceivedSize(self: StreamFileDownloader): uint64 {.impl: "streamfiledownloader_getDownloadReceivedSize".} =
  if self.downloadInfo != nil:
    self.downloadInfo.received
  else:
    0

proc unsignedToFloat(value: uint64): float32 =
  result = float32(value)

proc getDownloadProgress(self: StreamFileDownloader): float32 {.impl: "streamfiledownloader_getDownloadProgress".} =
  let info = self.downloadInfo
  if info == nil or info.total == 0:
    return 0.0'f32
  unsignedToFloat(info.received) / unsignedToFloat(info.total)

proc internalCall(T: typedesc[StreamFileDownloader], a0: pointer, a1: pointer, a2: proc (a0: pointer, a1: uint64) {.closure, raises: [].}, a3: StreamFileDownloaderDownloadInfo, a4: proc (a0: uint16, a1: pointer) {.closure, raises: [].}): int32 {.impl: "streamfiledownloader_internalCall".} = todo()

proc retryFileDownloader(self: StreamFileDownloader, fileInfo: FileInfo, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "streamfiledownloader_retryFileDownloader".} =
  discard
