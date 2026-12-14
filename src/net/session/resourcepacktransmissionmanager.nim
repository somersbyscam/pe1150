import api

proc construct(self: var ResourcePackTransmissionManager) {.impl: "resourcepacktransmissionmanager_construct".} =
  self.downloadManagers = initHashMap[uint32, HashMap[string, ResourcePackFileDownloaderManager]](10)
  self.uploadManagers = initHashMap[uint32, HashMap[string, ResourcePackFileUploadManager]](10)

proc destruct(self: var ResourcePackTransmissionManager) {.impl: "resourcepacktransmissionmanager_destruct".} =
  discard

proc update(self: var ResourcePackTransmissionManager) {.impl: "resourcepacktransmissionmanager_update".} =
  for _, inner in self.uploadManagers.pairs:
    for _, manager in inner.pairs:
      manager.update()
  for _, inner in self.downloadManagers.pairs:
    for _, manager in inner.pairs:
      manager.update()

proc getResourcePackUploadManager(self: var ResourcePackTransmissionManager, sender: PacketSender, id: NetworkIdentifier, packId: string): ResourcePackFileUploadManager {.impl: "resourcepacktransmissionmanager_getResourcePackUploadManager".} =
  let key = id.getHash()
  if key notin self.uploadManagers or packId notin self.uploadManagers.getPtr(key)[]:
    let picker = newSystemFilePicker()
    let uploader = newServerFileChunkUploader(sender, id)
    let manager = newResourcePackFileUploadManager(picker, uploader)
    self.uploadManagers.mgetOrPut(key, initHashMap[string, ResourcePackFileUploadManager](10))[packId] = manager
  self.uploadManagers.getOrDefault(key).getOrDefault(packId)

proc getResourcePackDownloadManager(self: var ResourcePackTransmissionManager, sender: PacketSender, id: NetworkIdentifier, packId: string): ResourcePackFileDownloaderManager {.impl: "resourcepacktransmissionmanager_getResourcePackDownloadManager".} =
  let key = id.getHash()
  if key notin self.downloadManagers or packId notin self.downloadManagers.getPtr(key)[]:
    let manager = newResourcePackFileDownloaderManager(sender, id)
    self.downloadManagers.mgetOrPut(key, initHashMap[string, ResourcePackFileDownloaderManager](10))[packId] = manager
  self.downloadManagers.getOrDefault(key).getOrDefault(packId)

proc getResourcePackDownloadManager(self: ResourcePackTransmissionManager, packId: string): ResourcePackFileDownloaderManager {.impl: "resourcepacktransmissionmanager_getResourcePackDownloadManagerV2".} =
  for _, inner in self.downloadManagers.pairs:
    for name, manager in inner.pairs:
      if name == packId:
        return manager
  nil

proc cleanupResourcePackManager(self: var ResourcePackTransmissionManager, id: NetworkIdentifier) {.impl: "resourcepacktransmissionmanager_cleanupResourcePackManager".} =
  let key = id.getHash()
  if self.uploadManagers.len != 0:
    self.uploadManagers.del(key)
  if self.downloadManagers.len != 0 and key in self.downloadManagers:
    for _, manager in self.downloadManagers.getOrDefault(key).pairs:
      manager.cancel()
    self.downloadManagers.del(key)
