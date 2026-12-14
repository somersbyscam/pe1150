import api
import core/resource/coreresourceutil

proc construct(self: ZipPackAccessStrategy, location: ResourceLocation, encrypted: bool, subPath: string) {.impl: "zippackaccessstrategy_construct".} =
  self.assetSetGenerated = false
  self.unk3c = 0
  self.packName = Util.getFileName(location.path)
  self.packLocation = location
  self.subPath = subPath
  self.fileInterface = nil
  if encrypted:
    self.fileInterface = newEncryptedFileInterface(location.unk8, location.fileSystem)

proc destruct(self: ZipPackAccessStrategy) {.impl: "zippackaccessstrategy_destruct".} =
  if self.pendingWrites.len != 0 or self.pendingDeletes.len != 0:
    let progress = newZipUtilsZipProgress()
    let temp = McFile.getUniqueFilePathForDirectory(Util.format("%s/AccessStrategy/zip", [fmtArg(AppPlatform.singleton().getTempPath())]))
    discard McFile.createFolder(temp)
    if ZipUtils.unzip(self.packLocation.getFullPath(), temp, progress, initZipUtilsUnzipSettings()) == 0:
      for entry in self.pendingWrites:
        discard writeWholeFile(temp & "/" & entry.path, "w+", entry.data)
      for path in self.pendingDeletes:
        let file = temp & "/" & path
        if McFile.exists(file):
          discard McFile.deleteFile(file)
      var settings = initZipUtilsZipSettings()
      settings.unk30 = true
      discard ZipUtils.zip(temp, self.packLocation.getFullPath(), progress, initZipUtilsZipSettings(settings))
  self.fileInterface = nil

proc getPackSize(self: ZipPackAccessStrategy): uint64 {.impl: "zippackaccessstrategy_getPackSize".} =
  uint64(McFile.getSize(self.packLocation.path))

proc getPackLocation(self: ZipPackAccessStrategy): ResourceLocation {.impl: "zippackaccessstrategy_getPackLocation".} =
  self.packLocation

proc getPackName(self: ZipPackAccessStrategy): string {.impl: "zippackaccessstrategy_getPackName".} =
  self.packName

proc isIncomplete(self: ZipPackAccessStrategy): bool {.impl: "zippackaccessstrategy_isIncomplete".} =
  false

proc generateAssetSet(self: ZipPackAccessStrategy) {.impl: "zippackaccessstrategy_generateAssetSet".} =
  let self {.cursor.} = self
  let add = proc (path: string) {.closure, raises: [].} =
    discard self.assetSet.incl(path)
  self.forEachIn("", add, false)
  if self.assetSet.len == 0:
    discard self.packLocation.getFullPath()
  self.assetSetGenerated = true

proc hasAsset(self: ZipPackAccessStrategy, path: string): bool {.impl: "zippackaccessstrategy_hasAsset".} =
  if self.assetSetGenerated:
    if path in self.assetSet:
      return true
    for entry in self.pendingWrites:
      if entry.path == path:
        return true
    return false
  var zip = initZipFile(self.getFileInterface(), self.packLocation.getFullPath(), addr self.unk3c)
  if zip.handle != nil:
    result = unzLocateFile(zip.handle, self.subPath & path, 2) == 0
  zip.destruct()

proc tryReadFromPendingQueue(self: ZipPackAccessStrategy, path: string, output: var string): bool {.impl: "zippackaccessstrategy_tryReadFromPendingQueue".} =
  for entry in self.pendingWrites:
    if entry.path == path:
      output = entry.data
      return true
  false

proc getFileInterface(self: ZipPackAccessStrategy): FileInterface {.impl: "zippackaccessstrategy_getFileInterface".} =
  if self.fileInterface == nil:
    AppPlatform.singleton().getFileInterface(self.packLocation.fileSystem)
  else:
    self.fileInterface

proc hasFolder(self: ZipPackAccessStrategy, path: string): bool {.impl: "zippackaccessstrategy_hasFolder".} =
  var zip = initZipFile(self.getFileInterface(), self.packLocation.getFullPath(), addr self.unk3c)
  if zip.handle != nil:
    var prefix = self.subPath & path
    if prefix.len == 0 or prefix[^1] != '/':
      prefix.add '/'
    if unzGoToFirstFile(zip.handle) == 0:
      while true:
        var name = ""
        discard unzGetCurrentFileInfo(zip.handle, name, 0x100)
        if Util.startsWith(name, prefix):
          result = true
          break
        if unzGoToNextFile(zip.handle) != 0:
          break
  zip.destruct()

proc getAsset(self: ZipPackAccessStrategy, path: string, output: var string): bool {.impl: "zippackaccessstrategy_getAsset".} =
  output = ""
  var zip = initZipFile(self.getFileInterface(), self.packLocation.getFullPath(), addr self.unk3c)
  if zip.handle != nil:
    if unzLocateFile(zip.handle, self.subPath & path, 2) == 0:
      discard unzOpenCurrentFile(zip.handle)
      while true:
        let size = output.len
        output.setLen(size + 0x400)
        let got = unzReadCurrentFile(zip.handle, addr output[size], 0x400)
        doAssert size + int(got) >= 0
        output.setLen(size + int(got))
        if got <= 0:
          break
      result = output.len != 0
    else:
      for entry in self.pendingWrites:
        if entry.path == path:
          output = entry.data
          result = true
          break
  zip.destruct()

proc isWritable(self: ZipPackAccessStrategy): bool {.impl: "zippackaccessstrategy_isWritable".} =
  self.fileInterface == nil

proc writeAsset(self: ZipPackAccessStrategy, path: string, data: string): bool {.impl: "zippackaccessstrategy_writeAsset".} =
  if not self.isWritable():
    return false
  threadMutexLock(addr self.unk3c)
  self.pendingWrites.add (path: path, data: data)
  threadMutexUnlock(addr self.unk3c)
  true

proc deleteAsset(self: ZipPackAccessStrategy, path: string): bool {.impl: "zippackaccessstrategy_deleteAsset".} =
  if self.isWritable():
    self.pendingDeletes.add path
    return false
  true

proc forEachIn(self: ZipPackAccessStrategy, path: string, callback: proc (a0: string) {.closure, raises: [].}, recurse: bool) {.impl: "zippackaccessstrategy_forEachIn".} =
  var zip = initZipFile(self.getFileInterface(), self.packLocation.getFullPath(), addr self.unk3c)
  if zip.handle != nil:
    let prefix = self.subPath & path
    var status = unzGoToFirstFile(zip.handle)
    while status == 0:
      var name = ""
      discard unzGetCurrentFileInfo(zip.handle, name, 0x100)
      if Util.startsWith(name, prefix):
        doAssert callback != nil
        callback(name)
      status = unzGoToNextFile(zip.handle)
  zip.destruct()

proc getStrategyType(self: ZipPackAccessStrategy): int32 {.impl: "zippackaccessstrategy_getStrategyType".} =
  1

proc createSubPack(self: ZipPackAccessStrategy, path: string): PackAccessStrategy {.impl: "zippackaccessstrategy_createSubPack".} =
  newZipPackAccessStrategy(self.packLocation, false, self.subPath & path)
