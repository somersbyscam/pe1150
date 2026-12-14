import api

proc construct(self: IFileChunkUploader) {.impl: "ifilechunkuploader_construct".} =
  discard

proc destruct(self: IFileChunkUploader) {.impl: "ifilechunkuploader_destruct".} =
  discard

proc update(self: IFileChunkUploader) {.impl: "ifilechunkuploader_update".} =
  discard

proc getServerMissingChunks(self: IFileChunkUploader, fileInfo: FileInfo, callback: proc (a0: seq[UploadChunkInfo]) {.closure, raises: [].}) {.impl: "ifilechunkuploader_getServerMissingChunks".} =
  callback(@[])

proc confirmChunkReceived(self: IFileChunkUploader, fileInfo: FileInfo, chunk: UploadChunkInfo) {.impl: "ifilechunkuploader_confirmChunkReceived".} =
  discard

proc uploadChunk(self: IFileChunkUploader, fileInfo: FileInfo, chunk: UploadChunkInfo, data: seq[uint8], callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "ifilechunkuploader_uploadChunk".} =
  callback(false)

proc uploadStream(self: IFileChunkUploader, fileInfo: FileInfo, size: uint64, a2: string, reader: proc (a0: var uint64, a1: var seq[uint8]): bool {.closure, raises: [].}, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "ifilechunkuploader_uploadStream".} =
  callback(false)

proc getChunkInfo(self: IFileChunkUploader, fileInfo: FileInfo, index: int32): UploadChunkInfo {.impl: "ifilechunkuploader_getChunkInfo".} =
  initUploadChunkInfo(-1, high(uint64), 0'u64)
