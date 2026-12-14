import api

proc construct(self: MusicDownloader, a0: var ExternalContentManager, a1: ResourcePackRepository, a2: ResourcePackManager, a3: var WorldTemplateManager, a4: MinecraftEventing, a5: var ToastManager, a6: SoundEngine, a7: string) {.impl: "musicdownloader_construct".} = todo()

proc destruct(self: MusicDownloader) {.impl: "musicdownloader_destruct".} =
  PackDownloader_destruct(self)

proc onDownloadComplete(self: MusicDownloader, success: bool, path: string) {.impl: "musicdownloader_onDownloadComplete".} = todo()
