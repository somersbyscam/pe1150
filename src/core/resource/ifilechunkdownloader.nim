import api

proc construct(self: IFileChunkDownloader) {.impl: "ifilechunkdownloader_construct".} =
  discard

proc destruct(self: IFileChunkDownloader) {.impl: "ifilechunkdownloader_destruct".} =
  discard

proc update(self: IFileChunkDownloader) {.impl: "ifilechunkdownloader_update".} =
  discard
