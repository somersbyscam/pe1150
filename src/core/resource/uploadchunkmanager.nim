import api

proc construct(self: var UploadChunkManager) {.impl: "uploadchunkmanager_construct".} =
  self.fileSize = 0
  self.chunkSize = 0
  self.missingChunks = @[]

proc construct(self: var UploadChunkManager, fileSize: uint64, chunkSize: uint32) {.impl: "uploadchunkmanager_constructV2".} =
  self.fileSize = fileSize
  self.chunkSize = chunkSize
  self.missingChunks = @[]
  self.generateMissingChunks()

proc generateMissingChunks(self: var UploadChunkManager) {.impl: "uploadchunkmanager_generateMissingChunks".} =
  self.missingChunks.setLen(0)
  self.numChunks = 0
  if self.fileSize == 0 or self.chunkSize == 0:
    return
  var index = 0'i32
  var start = 0'u64
  while true:
    var finish = start + uint64(self.chunkSize)
    if self.fileSize < finish:
      finish = self.fileSize
    self.missingChunks.add initUploadChunkInfo(index, start, finish - 1)
    inc index
    if self.fileSize <= finish:
      break
    start = finish
  self.numChunks = index

proc reset(self: var UploadChunkManager) {.impl: "uploadchunkmanager_reset".} =
  self.generateMissingChunks()

proc reset(self: var UploadChunkManager, fileSize: uint64, chunkSize: uint32) {.impl: "uploadchunkmanager_resetV2".} =
  self.fileSize = fileSize
  self.chunkSize = chunkSize
  self.generateMissingChunks()

proc reset(self: var UploadChunkManager, fileSize: uint64) {.impl: "uploadchunkmanager_resetV3".} =
  self.fileSize = fileSize
  self.generateMissingChunks()

proc confirmChunkReceived(self: var UploadChunkManager, chunk: UploadChunkInfo) {.impl: "uploadchunkmanager_confirmChunkReceived".} =
  for i in 0 ..< self.missingChunks.len:
    if self.missingChunks[i].index == chunk.index and self.missingChunks[i].startByte == chunk.startByte and self.missingChunks[i].endByte == chunk.endByte:
      self.missingChunks.delete(i)
      return

proc getMissingChunks(self: UploadChunkManager): seq[UploadChunkInfo] {.impl: "uploadchunkmanager_getMissingChunks".} =
  self.missingChunks

proc getDownloadedBytes(self: UploadChunkManager): int64 {.impl: "uploadchunkmanager_getDownloadedBytes".} =
  if 0 < self.numChunks:
    if self.missingChunks.len == 0:
      return cast[int64](self.fileSize)
    return cast[int64](uint64(cast[uint32](self.numChunks - int32(self.missingChunks.len))) * uint64(self.chunkSize))
  0

proc getProgress(self: UploadChunkManager): float32 {.impl: "uploadchunkmanager_getProgress".} =
  if 0 < self.numChunks:
    return float32(cast[uint64](self.getDownloadedBytes())) / float32(self.fileSize)
  0'f32

proc getChunkInfo(self: UploadChunkManager, index: int32): UploadChunkInfo {.impl: "uploadchunkmanager_getChunkInfo".} =
  for chunk in self.missingChunks:
    if chunk.index == index:
      return chunk
  initUploadChunkInfo(-1, high(uint64), 0'u64)
