import std/strutils
import api
import game/components/componentstypes
import core/util/jsontext
import core/resource/coreresourceutil

proc construct(self: DirectoryPackWithEncryptionAccessStrategy, location: ResourceLocation) {.impl: "directorypackwithencryptionaccessstrategy_construct".} =
  let self {.cursor.} = self
  self.packName = ""
  self.packLocation = location
  self.unk18 = location
  self.subStrategy = nil
  self.assetSet = initHashSetStd[string](10)
  self.path = McFile.cleanPath(location.getFullPath()) & "/"
  let parts = Util.split(self.path, '/')
  if parts.len != 0:
    self.packName = parts[^1]
  discard McFile.forEachIn(self.path, false, proc (entry: string, a1: pointer) {.closure, raises: [].} =

    var contentId = ""
    if not EncryptedFileInterface.isEncryptedZip(entry, contentId, location.fileSystem):
      return
    self.unk18.path = entry
    self.unk18.fileSystem = location.fileSystem
    self.subStrategy = newZipPackAccessStrategy(self.unk18, true, "")
    if not self.hasAsset("contents.json"):
      self.subStrategy.generateAssetSet()
      return
    var text = ""
    if self.getAsset("contents.json", text):
      var root = jsonNull()
      var reader = initJsonReader()
      discard reader.parse(text, root, false)
      for item in root["content"]:
        self.assetSet.incl item["path"].asString(""))

proc destruct(self: DirectoryPackWithEncryptionAccessStrategy) {.impl: "directorypackwithencryptionaccessstrategy_destruct".} =
  discard

proc getPackSize(self: DirectoryPackWithEncryptionAccessStrategy): uint64 {.impl: "directorypackwithencryptionaccessstrategy_getPackSize".} =
  uint64(McFile.getSize(self.path))

proc getPackLocation(self: DirectoryPackWithEncryptionAccessStrategy): ResourceLocation {.impl: "directorypackwithencryptionaccessstrategy_getPackLocation".} =
  self.packLocation

proc getPackName(self: DirectoryPackWithEncryptionAccessStrategy): string {.impl: "directorypackwithencryptionaccessstrategy_getPackName".} =
  self.packName

proc isIncomplete(self: DirectoryPackWithEncryptionAccessStrategy): bool {.impl: "directorypackwithencryptionaccessstrategy_isIncomplete".} =
  McFile.exists(self.path & PackAccessStrategy.PACK_IMPORT_LOCK_FILE)

proc hasAsset(self: DirectoryPackWithEncryptionAccessStrategy, path: string): bool {.impl: "directorypackwithencryptionaccessstrategy_hasAsset".} =
  if McFile.exists(self.path & path):
    return true
  if self.assetSet.len == 0:
    self.subStrategy.hasAsset(path)
  else:
    path in self.assetSet

proc hasFolder(self: DirectoryPackWithEncryptionAccessStrategy, path: string): bool {.impl: "directorypackwithencryptionaccessstrategy_hasFolder".} =
  McFile.folderExists(self.path & path)

proc getAsset(self: DirectoryPackWithEncryptionAccessStrategy, path: string, output: var string): bool {.impl: "directorypackwithencryptionaccessstrategy_getAsset".} =
  output = AppPlatform.singleton().readAssetFile(self.path & path)
  if output.len != 0:
    return true
  self.subStrategy.getAsset(path, output)

proc deleteAsset(self: DirectoryPackWithEncryptionAccessStrategy, path: string): bool {.impl: "directorypackwithencryptionaccessstrategy_deleteAsset".} =
  McFile.deleteFile(self.path & path)

proc writeAsset(self: DirectoryPackWithEncryptionAccessStrategy, path: string, data: string): bool {.impl: "directorypackwithencryptionaccessstrategy_writeAsset".} =
  writeWholeFile(self.path & path, "w+", data) == data.len

proc forEachIn(self: DirectoryPackWithEncryptionAccessStrategy, path: string, callback: proc (a0: string) {.closure, raises: [].}, recurse: bool) {.impl: "directorypackwithencryptionaccessstrategy_forEachIn".} =
  let base = self.path
  let action = proc (full: string, a1: pointer) {.closure, raises: [].} =
    let i = full.find(base)
    callback(full.substr(i + base.len))
  discard McFile.forEachIn(self.path & path, true, action)

proc getStrategyType(self: DirectoryPackWithEncryptionAccessStrategy): int32 {.impl: "directorypackwithencryptionaccessstrategy_getStrategyType".} =
  2

proc createSubPack(self: DirectoryPackWithEncryptionAccessStrategy, path: string): PackAccessStrategy {.impl: "directorypackwithencryptionaccessstrategy_createSubPack".} =
  var location: ResourceLocation
  location.path = self.packLocation.path & path
  location.fileSystem = self.packLocation.fileSystem
  location.unk8 = ""
  newDirectoryPackWithEncryptionAccessStrategy(location)

proc isWritable(self: DirectoryPackWithEncryptionAccessStrategy): bool {.impl: "directorypackwithencryptionaccessstrategy_isWritable".} =
  false

proc generateAssetSet(self: DirectoryPackWithEncryptionAccessStrategy) {.impl: "directorypackwithencryptionaccessstrategy_generateAssetSet".} =
  discard
