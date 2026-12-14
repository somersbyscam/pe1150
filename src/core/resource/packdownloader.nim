import api

proc construct(self: PackDownloader, a0: var ExternalContentManager, a1: ResourcePackRepository, a2: ResourcePackManager, a3: var WorldTemplateManager, a4: MinecraftEventing, a5: var ToastManager, a6: string, a7: seq[PackIdVersion], a8: string) {.impl: "packdownloader_construct".} = todo()

proc destruct(self: PackDownloader) {.impl: "packdownloader_destruct".} = todo()

proc getId(self: PackDownloader): string {.impl: "packdownloader_getId".} =
  self.id

proc downloadContent(self: PackDownloader, a0: string, a1: string, a2: string, a3: bool, callback: proc (a0: DownloadState) {.closure, raises: [].}) {.impl: "packdownloader_downloadContent".} = todo()

proc cancelDownload(self: PackDownloader) {.impl: "packdownloader_cancelDownload".} =
  FileDownloadManager_cancelDownload(self)
  if McFile.exists(self.downloadPath):
    discard McFile.deleteFile(self.downloadPath)

proc getDownloadProgress(self: PackDownloader): float32 {.impl: "packdownloader_getDownloadProgress".} = todo()

proc onDownloadComplete(self: PackDownloader, success: bool, path: string) {.impl: "packdownloader_onDownloadComplete".} = todo()
