import api

proc construct(self: ResourcePackFileUploadManager, filePicker: IFilePicker, uploader: IFileChunkUploader) {.impl: "resourcepackfileuploadmanager_construct".} =
  construct(FileUploadManager(self), filePicker, uploader)
  self.tempZips = @[]

proc destruct(self: ResourcePackFileUploadManager) {.impl: "resourcepackfileuploadmanager_destruct".} =
  for path in self.tempZips:
    if McFile.exists(path):
      discard McFile.deleteEmptyDirectory(path)
  FileUploadManager_destruct(self)

proc uploadResourcePack(self: ResourcePackFileUploadManager, a0: string, location: ResourceLocation, a2: bool) {.impl: "resourcepackfileuploadmanager_uploadResourcePack".} =
  let fullPath = location.getFullPath()
  discard AppPlatform.singleton().getFileInterface(location.fileSystem)
  if a2:
    self.uploadFile(a0, fullPath, 0x100000, false)
  else:
    let zipPath = Util.format("%s/%s.zip", [fmtArg(AppPlatform.singleton().getTempPath()), fmtArg(a0)])
    self.uploadResourcePackFolder(a0, location, zipPath)

proc uploadResourcePackFolder(self: ResourcePackFileUploadManager, a0: string, location: ResourceLocation, a2: string) {.impl: "resourcepackfileuploadmanager_uploadResourcePackFolder".} =
  self.tempZips.add a2

  let owner = weak(self)

  let task = proc (): bool {.closure, raises: [].} =
    let manager = owner.lock()
    if manager != nil:
      if not McFile.exists(a2):
        var settings = initZipUtilsZipSettings()
        settings.unk30 = true
        let progress = newZipUtilsZipProgress()
        if ZipUtils.zip(location.getFullPath(), a2, progress, settings) < 0:
          return true
      manager.addCallbackQueue(proc () {.closure, raises: [].} =
        let target = owner.lock()
        if target != nil:
          target.uploadFile(a0, a2, 0x100000, false))
    true
  TaskGroup.DISK.queue(task, nil, 1, -1)
