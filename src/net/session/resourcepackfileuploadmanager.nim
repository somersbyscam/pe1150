import api
import std/tables

type FolderZip = object
  weakAnchor: WeakAnchor
  path: string

proc `=destroy`(archive: FolderZip) =
  `=destroy`(archive.weakAnchor)
  if archive.path.len != 0: discard McFile.deleteFile(archive.path)
  `=destroy`(archive.path)

proc `=copy`(dest: var FolderZip, source: FolderZip) {.error.}

type
  FolderPicker = ref object of SystemFilePicker
    archive: ref FolderZip
  PreparedPack = object
    source, checksum: string
    archive: WeakRef[ref FolderZip]

# keep active uploads on their original archive while the disk worker prepares a replacement
var prepared {.threadvar.}: Table[string, PreparedPack]

proc prepareFolder(source, path: string): ref FolderZip =
  let checksum = CryptoUtils.getDirectroyChecksum(source)
  let cached = prepared.getOrDefault(path)
  let current = cached.archive.lock()
  if current != nil and cached.source == source and cached.checksum == checksum and
      McFile.exists(current.path):
    return current

  var settings = initZipUtilsZipSettings()
  settings.unk30 = true
  let fresh = McFile.getUniqueFilePathForFile(path)
  if ZipUtils.zip(source, fresh, newZipUtilsZipProgress(), settings) != 0:
    discard McFile.deleteFile(fresh)
    return nil
  new(result)
  result.path = fresh
  prepared[path] = PreparedPack(source: source, checksum: checksum, archive: weak(result))

proc construct(self: ResourcePackFileUploadManager, filePicker: IFilePicker, uploader: IFileChunkUploader) {.impl: "resourcepackfileuploadmanager_construct".} =
  construct(FileUploadManager(self), filePicker, uploader)
  self.tempZips = @[]

proc destruct(self: ResourcePackFileUploadManager) {.impl: "resourcepackfileuploadmanager_destruct".} =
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
  if self.tempZips.len != 0: return
  self.tempZips.add a2

  let owner = weak(self)

  let task = proc (): bool {.closure, raises: [].} =
    let manager = owner.lock()
    if manager != nil:
      let archive = prepareFolder(location.getFullPath(), a2)
      manager.addCallbackQueue(proc () {.closure, raises: [].} =
        let target = owner.lock()
        if target != nil:
          if archive == nil:
            target.tempZips.setLen(0)
            target.setFailed()
          else:
            target.filePicker = FolderPicker(archive: archive)
            target.uploadFile(a0, archive.path, 0x100000, false))
    true
  TaskGroup.DISK.queue(task, nil, 1, -1)
