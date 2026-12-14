import api

proc construct(self: WorldFileDownloadManager, a0: var LevelArchiver, a1: IFilePicker, a2: IFileChunkDownloader, a3: var UserAuthentication, a4: LevelStorageSource) {.impl: "worldfiledownloadmanager_construct".} =
  construct(FileDownloadManager(self), a1, a2)
  self.tempPath = AppPlatform.singleton().getTempPath() & "/"
  self.levelArchiver = addr a0
  self.storageSource = a4
  self.userAuthentication = addr a3
  self.unk6c = false
  self.importPending = false
  self.unk70 = ""
  self.unk74 = ""
  self.unk78 = ""

proc destruct(self: WorldFileDownloadManager) {.impl: "worldfiledownloadmanager_destruct".} =
  discard

proc downloadArchivedFile(self: WorldFileDownloadManager, a0: string, a1: string) {.impl: "worldfiledownloadmanager_downloadArchivedFile".} = todo()

proc update(self: WorldFileDownloadManager) {.impl: "worldfiledownloadmanager_update".} =
  FileDownloadManager_update(self)
  if self.importPending and self.unk6c:
    self.importLevel()
    self.importPending = false
    self.unk74 = ""

proc importLevel(self: WorldFileDownloadManager) {.impl: "worldfiledownloadmanager_importLevel".} = todo()

proc transformLevel(self: WorldFileDownloadManager, path: string) {.impl: "worldfiledownloadmanager_transformLevel".} = todo()

proc setRealmData(self: WorldFileDownloadManager, a0: string) {.impl: "worldfiledownloadmanager_setRealmData".} =
  let data = newLevelData()
  let name = I18n.get("realmsSettingsScreen.downloadWorldNameCopy", @[self.unk78])
  discard ExternalFileLevelStorage.readLevelDataFromFile(a0, data)
  data.setLevelName(name)
  ExternalFileLevelStorage.saveLevelData(a0, data)
  ExternalFileLevelStorage.makeReadableLevelnameFile(a0 & "\\levelname.txt", name)
  self.unk78 = ""
