import api
import std/strutils

proc construct(self: ExternalFileLevelStorageSource, filePathManager: ptr FilePathManager) {.impl: "externalfilelevelstoragesource_construct".} =
  self.filePathManager = filePathManager
  discard McFile.createFolder(filePathManager[].getWorldsPath())

proc addLevelSummaryIfExists(T: typedesc[ExternalFileLevelStorageSource], list: var seq[LevelSummary], path: string) {.impl: "externalfilelevelstoragesource_addLevelSummaryIfExists".} =
  let data = newLevelData()
  if ExternalFileLevelStorage.readLevelDataFromFile(path, data):
    list.add(initLevelSummary(data, path))

proc getLevelList(self: ExternalFileLevelStorageSource, list: var seq[LevelSummary]) {.impl: "externalfilelevelstoragesource_getLevelList".} =
  self.getLevelList(default(SortedMap[string, LevelSummary]), list)

proc getLevelList(self: ExternalFileLevelStorageSource, known: SortedMap[string, LevelSummary], list: var seq[LevelSummary]) {.impl: "externalfilelevelstoragesource_getLevelListV2".} =
  let target = addr list
  discard McFile.forEachIn(self.filePathManager[].getWorldsPath(), false,
    proc (path: string, info: pointer) {.closure, raises: [].} =
      if not McFile.isDirectory(cast[ptr McFileStat](info)[]):
        return
      if McFile.exists(Util.format("%s/%s", [fmtArg(path), fmtArg(LevelArchiver.IMPORT_LOCK_FILE)])):
        discard McFile.deleteDirectory(path, true)
        return
      let name = path.substr(path.rfind('/') + 1)
      if name notin known:
        ExternalFileLevelStorageSource.addLevelSummaryIfExists(target[], path)
      else:
        target[].add(known.getOrDefault(name)))

proc createLevelStorage(self: ExternalFileLevelStorageSource, levelId: string, a1: string, a2: string): LevelStorage {.impl: "externalfilelevelstoragesource_createLevelStorage".} =
  newDBStorage(levelId, self.getFullPath(levelId), a1, a2)

proc getFullPath(self: ExternalFileLevelStorageSource, levelId: string): string {.impl: "externalfilelevelstoragesource_getFullPath".} =
  self.filePathManager[].getWorldsPath() & levelId

proc deleteLevel(self: ExternalFileLevelStorageSource, levelId: string) {.impl: "externalfilelevelstoragesource_deleteLevel".} =
  discard McFile.deleteDirectory(self.getFullPath(levelId), true)

proc getFullPath2(self: ExternalFileLevelStorageSource, levelId: string): string {.impl: "externalfilelevelstoragesource_getFullPath2".} =
  self.filePathManager[].getWorldsPath() & levelId

proc renameLevel(self: ExternalFileLevelStorageSource, levelId: string, name: string): bool {.impl: "externalfilelevelstoragesource_renameLevel".} =
  let data = newLevelData()
  if not ExternalFileLevelStorage.readLevelDataFromFile(self.getFullPath(levelId), data):
    return false
  data.setLevelName(name)
  ExternalFileLevelStorage.saveLevelData(self.getFullPath(levelId), data)
  ExternalFileLevelStorage.makeReadableLevelnameFile(self.getFullPath(levelId) & "/levelname.txt", name)
  true

proc copyLevelFromFilePath(self: ExternalFileLevelStorageSource, path: string) {.impl: "externalfilelevelstoragesource_copyLevelFromFilePath".} =
  let worlds = self.filePathManager[].getWorldsPath()
  discard McFile.deleteDirectory(worlds, true)
  discard McFile.createFolder(worlds)
  discard McFile.copyDirectory(path, worlds)

proc isConvertible(self: ExternalFileLevelStorageSource, levelId: string): bool {.impl: "externalfilelevelstoragesource_isConvertible".} =
  false

proc requiresConversion(self: ExternalFileLevelStorageSource, levelId: string): bool {.impl: "externalfilelevelstoragesource_requiresConversion".} =
  false

proc convertLevel(self: ExternalFileLevelStorageSource, levelId: string, listener: ptr ProgressListener): bool {.impl: "externalfilelevelstoragesource_convertLevel".} =
  false

proc getBasePath(self: ExternalFileLevelStorageSource): string {.impl: "externalfilelevelstoragesource_getBasePath".} =
  self.filePathManager[].getWorldsPath()

proc getName(self: ExternalFileLevelStorageSource): string {.impl: "externalfilelevelstoragesource_getName".} =
  ExternalFileLevelStorageSource.levelStorageName

proc getLevelData(self: ExternalFileLevelStorageSource, levelId: string): LevelData {.impl: "externalfilelevelstoragesource_getLevelData".} =
  result = newLevelData()
  discard ExternalFileLevelStorage.readLevelDataFromFile(self.getFullPath(levelId), result)

proc setLevelData(self: ExternalFileLevelStorageSource, levelId: string, data: LevelData) {.impl: "externalfilelevelstoragesource_setLevelData".} =
  ExternalFileLevelStorage.saveLevelData(self.getFullPath(levelId), data)

proc isNewLevelIdAcceptable(self: ExternalFileLevelStorageSource, levelId: string): bool {.impl: "externalfilelevelstoragesource_isNewLevelIdAcceptable".} =
  true

proc clearAll(self: ExternalFileLevelStorageSource) {.impl: "externalfilelevelstoragesource_clearAll".} =
  discard

proc destruct(self: ExternalFileLevelStorageSource) {.impl: "externalfilelevelstoragesource_destruct".} =
  discard
