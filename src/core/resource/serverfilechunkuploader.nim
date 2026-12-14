import api

proc construct(self: ServerFileChunkUploader, packetSender: PacketSender, networkId: NetworkIdentifier) {.impl: "serverfilechunkuploader_construct".} =
  construct(IFileChunkUploader(self))
  self.packetSender = packetSender
  self.networkId = networkId
  self.packName = ""
  self.hash = ""
  construct(self.chunkManager)

proc destruct(self: ServerFileChunkUploader) {.impl: "serverfilechunkuploader_destruct".} =
  discard

proc update(self: ServerFileChunkUploader) {.impl: "serverfilechunkuploader_update".} =
  discard

proc initFileUploader(self: ServerFileChunkUploader, name: string, fileInfo: FileInfo, chunkSize: int32, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "serverfilechunkuploader_initFileUploader".} =
  if self.packName.len == 0:
    self.packName = name
    self.hash = fileInfo.unkc
    self.chunkManager.reset(fileInfo.size, uint32(chunkSize))
    let packet = ResourcePackDataInfoPacket()
    packet.unk4 = 2
    packet.unk8 = 0
    packet.packId = self.packName
    packet.maxChunkSize = uint32(chunkSize)
    packet.chunkCount = uint32(self.chunkManager.getMissingChunks().len)
    packet.compressedPackSize = fileInfo.size
    packet.hash = self.hash
    self.packetSender.send(self.networkId, packet)
    self.initialized = true
    callback(true)
  else:
    callback(false)

proc getServerMissingChunks(self: ServerFileChunkUploader, fileInfo: FileInfo, callback: proc (a0: seq[UploadChunkInfo]) {.closure, raises: [].}) {.impl: "serverfilechunkuploader_getServerMissingChunks".} =
  if self.packName.len != 0 and fileInfo.unkc == self.hash:
    callback(self.chunkManager.getMissingChunks())
  else:
    callback(@[])

proc validateFile(self: ServerFileChunkUploader, fileInfo: FileInfo): bool {.impl: "serverfilechunkuploader_validateFile".} =
  self.packName.len != 0 and fileInfo.unkc == self.hash

proc confirmChunkReceived(self: ServerFileChunkUploader, fileInfo: FileInfo, chunk: UploadChunkInfo) {.impl: "serverfilechunkuploader_confirmChunkReceived".} =
  if self.packName.len != 0 and fileInfo.unkc == self.hash:
    self.chunkManager.confirmChunkReceived(chunk)

proc uploadChunk(self: ServerFileChunkUploader, fileInfo: FileInfo, chunk: UploadChunkInfo, data: seq[uint8], callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "serverfilechunkuploader_uploadChunk".} =
  if self.packName.len != 0 and fileInfo.unkc == self.hash:
    let packet = newResourcePackChunkDataPacket(self.packName, chunk.index, chunk.startByte, data)
    packet.unk8 = 0
    self.packetSender.send(self.networkId, packet)
    callback(true)
  else:
    callback(false)

proc canCancelUpload(self: ServerFileChunkUploader, fileInfo: FileInfo): bool {.impl: "serverfilechunkuploader_canCancelUpload".} =
  false

proc cancelUpload(self: ServerFileChunkUploader, fileInfo: FileInfo) {.impl: "serverfilechunkuploader_cancelUpload".} =
  discard

proc getUploadProgress(self: ServerFileChunkUploader, fileInfo: FileInfo): float32 {.impl: "serverfilechunkuploader_getUploadProgress".} =
  0.0'f32

proc getChunkInfo(self: ServerFileChunkUploader, fileInfo: FileInfo, index: int32): UploadChunkInfo {.impl: "serverfilechunkuploader_getChunkInfo".} =
  if self.packName.len != 0 and fileInfo.unkc == self.hash:
    return self.chunkManager.getChunkInfo(index)
  initUploadChunkInfo(-1, high(uint64), 0'u64)
