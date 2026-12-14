import api

proc hasFile(self: FileUploadManager): bool =
  self.fileInfo.unk0.len != 0 and self.fileInfo.unkc.len != 0 and self.fileInfo.size != 0

proc construct(self: var FileUploadManagerMultiPartStreamHelper) {.impl: "fileuploadmanager_construct".} =
  self = FileUploadManagerMultiPartStreamHelper(unk0: false, unk1: false, head: "", tail: "")

proc construct(self: FileUploadManager, filePicker: IFilePicker, uploader: IFileChunkUploader) {.impl: "fileuploadmanager_constructV2".} =
  self.fileInfo = FileInfo(unk0: "", size: 0, unkc: "")
  construct(self.multiPart)
  self.state = 0
  self.chunkSize = 0
  self.filePicker = filePicker
  self.uploader = uploader
  self.uploadAllAtOnce = false
  self.continueOnReception = false
  self.useStream = false
  self.callbacks.constructQueue()

proc destruct(self: FileUploadManager) {.impl: "fileuploadmanager_destruct".} =
  discard

proc update(self: FileUploadManager) {.impl: "fileuploadmanager_update".} =
  self.uploader.update()

  var callback: proc () {.closure, raises: [].}
  while pop[proc () {.closure, raises: [].}](self.callbacks, callback):
    callback()

proc uploadFile(self: FileUploadManager, a0: string, a1: string, chunkSize: int32, a3: bool) {.impl: "fileuploadmanager_uploadFile".} =
  let owner = weak(self)
  if self.hasFile():
    return
  self.state = 1
  self.chunkSize = chunkSize
  let picked = proc (ok: bool, info: FileInfo) {.closure, raises: [].} =

    let self = owner.lock()
    if self.isNil:
      return
    if not ok:
      self.state = 5
      return
    self.fileInfo = info
    self.generateMultiPartHelper()
    let started = proc (ok: bool) {.closure, raises: [].} =

      let self = owner.lock()
      if self.isNil:
        return
      if not ok:
        self.state = 5
      elif a3:
        if self.useStream:
          if self.hasFile():
            self.uploadStream2()
        else:
          self.resumeUpload()
    self.uploader.initFileUploader(a0, self.fileInfo, chunkSize, started)
  self.filePicker.initFilePick(a1, picked)

proc uploadChunk(self: FileUploadManager, index: int32) {.impl: "fileuploadmanager_uploadChunk".} =
  if self.hasFile():
    self.uploadChunk(self.uploader.getChunkInfo(self.fileInfo, index))

proc uploadChunk(self: FileUploadManager, chunk: UploadChunkInfo) {.impl: "fileuploadmanager_uploadChunkV2".} =
  let owner = weak(self)
  if not chunk.isValid():
    return
  self.state = 2
  let work = proc (): bool {.closure, raises: [].} =

    let self = owner.lock()
    if self.isNil:
      return true
    let size = chunk.size()
    var data: seq[uint8]
    discard self.filePicker.readBytes(self.fileInfo, chunk.startByte, cast[uint64](int64(size)), data)
    let send = proc () {.closure, raises: [].} =

      let self = owner.lock()
      if self.isNil:
        return
      let sent = proc (ok: bool) {.closure, raises: [].} =

        let self = owner.lock()
        if self.isNil:
          return
        if not ok:
          self.state = 5
        elif self.continueOnReception:
          self.resumeUpload()
      self.uploader.uploadChunk(self.fileInfo, chunk, data, sent)
    self.callbacks.push(send)
    true
  TaskGroup.DISK.queue(work, nil, 1, -1)

proc uploadChunkIfOpen(self: FileUploadManager, chunk: UploadChunkInfo) {.impl: "fileuploadmanager_uploadChunkIfOpen".} =
  if self.hasFile():
    self.uploadChunk(chunk)

proc uploadStream(self: FileUploadManager) {.impl: "fileuploadmanager_uploadStream".} =
  if self.hasFile():
    self.uploadStream2()

proc uploadStream2(self: FileUploadManager) {.impl: "fileuploadmanager_uploadStream2".} =
  let owner = weak(self)
  let boundary = FileUploadManager.BOUNDARY
  let work = proc (): bool {.closure, raises: [].} =

    let self = owner.lock()
    if self.isNil:
      return true
    let start = proc () {.closure, raises: [].} =

      let self = owner.lock()
      if self.isNil:
        return
      let reader = proc (count: var uint64, data: var seq[uint8]): bool {.closure, raises: [].} =

        let self = owner.lock()
        if self.isNil:
          return false
        self.state = 2
        data.setLen(0)
        if self.multiPart.unk0:
          for c in self.multiPart.head:
            data.add uint8(c)
          self.multiPart.unk0 = false
          count = uint64(data.len)
          return true
        if self.multiPart.position < self.multiPart.fileSize:

          let got = cast[uint64](self.filePicker.readBytes(self.fileInfo, self.multiPart.position, count, data))
          count = got
          self.multiPart.position += got
          return true
        if self.multiPart.unk1:
          for c in self.multiPart.tail:
            data.add uint8(c)
          self.multiPart.unk1 = false
          count = uint64(data.len)
          return false
        count = 0
        false
      let finished = proc (ok: bool) {.closure, raises: [].} =

        let self = owner.lock()
        if self.isNil:
          return
        self.state = if ok: 4 else: 5
      self.uploader.uploadStream(self.fileInfo, self.multiPart.totalSize, boundary, reader, finished)
    self.callbacks.push(start)
    true
  TaskGroup.DISK.queue(work, nil, 1, -1)

proc canCancelUpload(self: FileUploadManager): bool {.impl: "fileuploadmanager_canCancelUpload".} =
  if not self.hasFile():
    return false
  self.uploader.canCancelUpload(self.fileInfo)

proc cancelUpload(self: FileUploadManager) {.impl: "fileuploadmanager_cancelUpload".} =
  if self.hasFile():
    self.uploader.cancelUpload(self.fileInfo)
  self.state = 5

proc getUploadState(self: FileUploadManager): int32 {.impl: "fileuploadmanager_getUploadState".} =
  self.state

proc getUploadProgress(self: FileUploadManager): float32 {.impl: "fileuploadmanager_getUploadProgress".} =
  if not self.hasFile():
    return 0.0'f32
  self.uploader.getUploadProgress(self.fileInfo)

proc getFileSize(self: FileUploadManager): uint64 {.impl: "fileuploadmanager_getFileSize".} =
  if self.fileInfo.unk0.len == 0 or self.fileInfo.unkc.len == 0:
    return 0
  self.fileInfo.size

proc setUploadAllAtOnce(self: FileUploadManager, value: bool) {.impl: "fileuploadmanager_setUploadAllAtOnce".} =
  self.uploadAllAtOnce = value

proc setContinueOnReception(self: FileUploadManager, value: bool) {.impl: "fileuploadmanager_setContinueOnReception".} =
  self.continueOnReception = value

proc setUseStream(self: FileUploadManager, value: bool) {.impl: "fileuploadmanager_setUseStream".} =
  self.useStream = value

proc addCallbackQueue(self: FileUploadManager, callback: proc () {.closure, raises: [].}) {.impl: "fileuploadmanager_addCallbackQueue".} =
  push[proc () {.closure, raises: [].}](self.callbacks, callback)

proc setFailed(self: FileUploadManager) {.impl: "fileuploadmanager_setFailed".} =
  if self.hasFile():
    self.uploader.cancelUpload(self.fileInfo)
  self.state = 5

proc resumeUpload(self: FileUploadManager) {.impl: "fileuploadmanager_resumeUpload".} =
  let owner = weak(self)
  let missing = proc (chunks: seq[UploadChunkInfo]) {.closure, raises: [].} =

    let self = owner.lock()
    if self.isNil:
      return
    if chunks.len == 0:
      self.state = 4
      return
    for chunk in chunks:
      self.uploadChunk(chunk)
      if not self.uploadAllAtOnce:
        break
  self.uploader.getServerMissingChunks(self.fileInfo, missing)

proc generateMultiPartHelper(self: FileUploadManager) {.impl: "fileuploadmanager_generateMultiPartHelper".} =
  let boundary = FileUploadManager.BOUNDARY
  let first = Util.format("--%s\r\n", [fmtArg(boundary)])
  let extension = Util.getExtension(self.fileInfo.unk0)
  let disposition = Util.format("Content-Disposition: form-data; name=\"world\"; filename=\"world.%s\"\r\n", [fmtArg(extension)])
  let contentType = "Content-Type: application/octet-stream\r\n\r\n"
  self.multiPart.head = Util.format("%s%s%s", [fmtArg(first), fmtArg(disposition), fmtArg(contentType)])
  self.multiPart.unk0 = true
  self.multiPart.tail = Util.format("\r\n--%s--\r\n", [fmtArg(boundary)])
  self.multiPart.unk1 = true
  self.multiPart.position = 0
  self.multiPart.fileSize = self.fileInfo.size
  self.multiPart.totalSize = self.fileInfo.size + uint64(self.multiPart.head.len) + uint64(self.multiPart.tail.len)
