import api
import core/resource/coreresourceutil

proc construct(self: FileDownloadManager, filePicker: IFilePicker, downloader: IFileChunkDownloader) {.impl: "filedownloadmanager_construct".} =
  self.filePicker = filePicker
  self.downloader = downloader
  self.fileInfo = FileInfo(unk0: "", size: 0, unkc: "")
  self.state = DownloadState(0)
  self.callbacks.constructQueue()

proc destruct(self: FileDownloadManager) {.impl: "filedownloadmanager_destruct".} =
  discard

proc update(self: FileDownloadManager) {.impl: "filedownloadmanager_update".} =
  self.downloader.update()

  var callback: proc () {.closure, raises: [].}
  while pop[proc () {.closure, raises: [].}](self.callbacks, callback):
    callback()

proc downloadFile(self: FileDownloadManager, a0: string, a1: string, a2: string, size: uint64, callback: proc (a0: bool, a1: string) {.closure, raises: [].}) {.impl: "filedownloadmanager_downloadFile".} =
  let owner = weak(self)
  if self.fileInfo.unk0.len == 0 or self.fileInfo.unkc.len == 0 or self.fileInfo.size == 0:
    self.fileInfo = FileInfo(unk0: a2, size: 0, unkc: "")
    self.state = DownloadState(1)
    let started = proc (ok: bool) {.closure, raises: [].} =

      let self = owner.lock()
      if self.isNil:
        return
      if not ok:
        self.state = DownloadState(5)
        callback(false, "")
        return
      let received = proc (data: seq[uint8], length: uint64, offset: uint64, written: proc (a0: uint64) {.closure, raises: [].}) {.closure, raises: [].} =

        let self = owner.lock()
        if self.isNil:
          return
        self.state = DownloadState(2)
        self.writeData(data, length, offset, written)
      let finished = proc (ok: bool) {.closure, raises: [].} =

        let self = owner.lock()
        if self.isNil:
          return
        if ok:
          self.state = DownloadState(4)
          callback(true, self.fileInfo.unk0)
        else:
          self.state = DownloadState(5)
          callback(false, "")
      self.downloader.downloadFile(received, finished)
    self.downloader.initFileDownloader(a0, a1, self.fileInfo, size, started)
  else:
    callback(false, "")

proc canCancelDownload(self: FileDownloadManager): bool {.impl: "filedownloadmanager_canCancelDownload".} =
  self.downloader.canCancelDownload()

proc cancelDownload(self: FileDownloadManager) {.impl: "filedownloadmanager_cancelDownload".} =
  self.downloader.cancelDownload()
  self.state = DownloadState(5)

proc getDownloadState(self: FileDownloadManager): DownloadState {.impl: "filedownloadmanager_getDownloadState".} =
  self.state

proc getDownloadSize(self: FileDownloadManager): uint64 {.impl: "filedownloadmanager_getDownloadSize".} =
  self.downloader.getDownloadReceivedSize()

proc getDownloadProgress(self: FileDownloadManager): float32 {.impl: "filedownloadmanager_getDownloadProgress".} =
  self.downloader.getDownloadProgress()

proc getFileSize(self: FileDownloadManager): uint64 {.impl: "filedownloadmanager_getFileSize".} =
  self.downloader.getDownloadTotalSize()

proc writeData(self: FileDownloadManager, data: seq[uint8], a1: uint64, a2: uint64, callback: proc (a0: uint64) {.closure, raises: [].}) {.impl: "filedownloadmanager_writeData".} =
  let owner = weak(self)

  let chunk = data
  let work = proc (): bool {.closure, raises: [].} =

    let self = owner.lock()
    if self.isNil:
      return true
    let path = self.fileInfo.unk0
    if not McFile.exists(path):
      if a2 != 0:
        return false
      discard McFile.createFile(path)
    if uint64(McFile.getSize(path)) < a2:
      return false
    if self.filePicker.writeBytes(self.fileInfo, a2, a1, chunk):
      self.fileInfo.size = uint64(McFile.getSize(path))
    true
  let done = proc () {.closure, raises: [].} =

    callback(a1)
  TaskGroup.DISK.queue(work, done, 1, -1)
