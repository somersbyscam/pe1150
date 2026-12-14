import api

proc copyPack(T: typedesc[PackMover], manifest: PackManifest, destination: string, a2: bool, progress: var ZipUtilsZipProgressList, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "packmover_copyPack".} =
  PackMover.copyPack(manifest.getLocation(), int8(manifest.getManifestOrigin()) == 1, destination, a2, addr progress, callback)

proc copyPack(T: typedesc[PackMover], location: ResourceLocation, a1: bool, destination: string, a3: bool, progress: ptr ZipUtilsZipProgressList, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "packmover_copyPackV2".} =
  var done: ref bool
  new(done)
  done[] = false
  let work = proc (): bool {.closure, raises: [].} =

    let directory = McFile.getUniqueFilePathForDirectory(destination)
    let file = McFile.getUniqueFilePathForFile(destination)
    let source = location.getFullPath()
    if a1:
      if a3:
        discard McFile.deleteFile(file)
        done[] = McFile.copyFile(source, file)
      else:
        let own = newZipUtilsZipProgress()
        let current = if progress != nil: progress[].createProgress() else: own
        var settings = initZipUtilsUnzipSettings()
        settings.fileInterface = AppPlatform.singleton().getFileInterface(location.fileSystem)
        discard McFile.createFolder(directory)
        let lock = Util.format("%s/%s", [fmtArg(directory), fmtArg(PackAccessStrategy.PACK_IMPORT_LOCK_FILE)])
        if not McFile.createFile(lock):
          done[] = false
        elif ZipUtils.unzip(source, directory, current, initZipUtilsUnzipSettings(settings)) != 0:
          discard McFile.deleteDirectory(directory, true)
          done[] = false
        else:
          discard McFile.deleteFile(lock)
          done[] = true
    elif a3:
      let own = newZipUtilsZipProgress()
      let current = if progress != nil: progress[].createProgress() else: own
      let settings = initZipUtilsZipSettings()
      let temp = McFile.getUniqueFilePathForFile(Util.format("%s/packs/", [fmtArg(AppPlatform.singleton().getTempPath())]))
      if ZipUtils.zip(source, temp, current, initZipUtilsZipSettings(settings)) != 0:
        discard McFile.deleteFile(temp)
        done[] = false
      elif McFile.copyFile(temp, file):
        discard McFile.deleteFile(temp)
        done[] = true
      else:
        done[] = false
    else:
      discard McFile.deleteDirectory(directory, true)
      done[] = McFile.copyDirectory(source, directory)
    true
  let finish = proc () {.closure, raises: [].} =

    callback(done[])
  TaskGroup.DISK.queue(work, finish, 1, -1)
