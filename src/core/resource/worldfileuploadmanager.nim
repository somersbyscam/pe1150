import api

proc construct(self: WorldFileUploadManager, a0: var LevelArchiver, a1: IFilePicker, a2: IFileChunkUploader, a3: var UserAuthentication, a4: LevelStorageSource, a5: var EntitlementManager) {.impl: "worldfileuploadmanager_construct".} =
  construct(FileUploadManager(self), a1, a2)
  self.tempPath = AppPlatform.singleton().getTempPath() & "/"
  self.levelArchiver = addr a0
  self.storageSource = a4
  self.userAuthentication = addr a3
  self.entitlementManager = addr a5
  FileUploadManager(self).setUseStream(true)

proc destruct(self: WorldFileUploadManager) {.impl: "worldfileuploadmanager_destruct".} =
  discard

proc uploadArchivedFile(self: WorldFileUploadManager, a0: string, a1: string) {.impl: "worldfileuploadmanager_uploadArchivedFile".} =
  self.state = 1
  FileUploadManager(self).uploadFile(a0, a1, 0x100000, true)

proc uploadLocalWorldLevel(self: WorldFileUploadManager, a0: string, a1: string, a2: string) {.impl: "worldfileuploadmanager_uploadLocalWorldLevel".} = todo()

proc uploadLocalWorldLevel(self: WorldFileUploadManager, a0: string, a1: string) {.impl: "worldfileuploadmanager_uploadLocalWorldLevelV2".} = todo()
