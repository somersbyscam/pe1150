import std/strutils
import api

proc construct(self: DirectoryPackAccessStrategy, location: ResourceLocation, recurse: bool) {.impl: "directorypackaccessstrategy_construct".} =
  self.packName = ""
  self.packLocation = location
  self.path = McFile.cleanPath(location.getFullPath()) & "/"
  self.recurse = recurse
  let parts = Util.split(self.path, '/')
  if parts.len != 0:
    self.packName = parts[^1]

proc destruct(self: DirectoryPackAccessStrategy) {.impl: "directorypackaccessstrategy_destruct".} =
  discard

proc getPackSize(self: DirectoryPackAccessStrategy): uint64 {.impl: "directorypackaccessstrategy_getPackSize".} =
  uint64(McFile.getSize(self.path))

proc getPackLocation(self: DirectoryPackAccessStrategy): ResourceLocation {.impl: "directorypackaccessstrategy_getPackLocation".} =
  self.packLocation

proc getPackName(self: DirectoryPackAccessStrategy): string {.impl: "directorypackaccessstrategy_getPackName".} =
  self.packName

proc isIncomplete(self: DirectoryPackAccessStrategy): bool {.impl: "directorypackaccessstrategy_isIncomplete".} =
  McFile.exists(self.path & PackAccessStrategy.PACK_IMPORT_LOCK_FILE)

proc hasAsset(self: DirectoryPackAccessStrategy, path: string): bool {.impl: "directorypackaccessstrategy_hasAsset".} =
  McFile.exists(self.path & path)

proc hasFolder(self: DirectoryPackAccessStrategy, path: string): bool {.impl: "directorypackaccessstrategy_hasFolder".} =
  McFile.folderExists(self.path & path)

proc getAsset(self: DirectoryPackAccessStrategy, path: string, output: var string): bool {.impl: "directorypackaccessstrategy_getAsset".} =
  output = AppPlatform.singleton().readAssetFile(self.path & path)
  output.len != 0

proc deleteAsset(self: DirectoryPackAccessStrategy, path: string): bool {.impl: "directorypackaccessstrategy_deleteAsset".} =
  McFile.deleteFile(self.path & path)

proc writeAsset(self: DirectoryPackAccessStrategy, path: string, data: string): bool {.impl: "directorypackaccessstrategy_writeAsset".} =
  let file = stdioFopen(self.path & path, "w+")
  if file == nil:
    return false
  let written = stdioFwrite(if data.len > 0: unsafeAddr data[0] else: nil, 1, uint32(data.len), file)
  discard stdioFclose(file)
  written == uint32(data.len)

proc forEachIn(self: DirectoryPackAccessStrategy, path: string, callback: proc (a0: string) {.closure, raises: [].}, recurse: bool) {.impl: "directorypackaccessstrategy_forEachIn".} =
  let base = self.path
  let action = proc (full: string, a1: pointer) {.closure, raises: [].} =
    let i = full.find(base)
    callback(full.substr(i + base.len))
  discard McFile.forEachIn(self.path & path, self.recurse or recurse, action)

proc getStrategyType(self: DirectoryPackAccessStrategy): int32 {.impl: "directorypackaccessstrategy_getStrategyType".} =
  0

proc createSubPack(self: DirectoryPackAccessStrategy, path: string): PackAccessStrategy {.impl: "directorypackaccessstrategy_createSubPack".} =
  var location: ResourceLocation
  location.path = self.packLocation.path & path
  location.fileSystem = self.packLocation.fileSystem
  location.unk8 = ""
  newDirectoryPackAccessStrategy(location, int32(self.packLocation.fileSystem) != 1)

proc isWritable(self: DirectoryPackAccessStrategy): bool {.impl: "directorypackaccessstrategy_isWritable".} =
  true

proc generateAssetSet(self: DirectoryPackAccessStrategy) {.impl: "directorypackaccessstrategy_generateAssetSet".} =
  discard
