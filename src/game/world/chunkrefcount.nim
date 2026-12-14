import api

proc construct(self: var ChunkRefCount) {.impl: "chunkrefcount_construct".} =
  self.refCount = 0
  self.chunk = nil

proc construct(self: var ChunkRefCount, chunk: LevelChunk, refCount: int32) {.impl: "chunkrefcount_constructV2".} =
  self.refCount = refCount
  self.chunk = chunk

proc construct2(self: var ChunkRefCount, chunk: var LevelChunk, refCount: int32) {.impl: "chunkrefcount_construct2".} =
  self.refCount = refCount
  self.chunk = chunk
  chunk = nil

proc construct(self: var ChunkRefCount, other: var ChunkRefCount) {.impl: "chunkrefcount_constructV3".} =
  self.chunk = other.chunk
  other.chunk = nil
  self.refCount = other.refCount
  other.refCount = 0

proc destruct(self: var ChunkRefCount) {.impl: "chunkrefcount_destruct".} =
  if self.chunk != nil:
    self.chunk.destruct()
  self.chunk = nil

proc assign(self: var ChunkRefCount, other: var ChunkRefCount): ptr ChunkRefCount {.impl: "chunkrefcount_assign".} =
  let moved = other.chunk
  other.chunk = nil
  let old = self.chunk
  self.chunk = moved
  if old != nil:
    old.destruct()
  let count = other.refCount
  self.refCount = count
  other.refCount = 0
  addr self

proc get(self: ChunkRefCount): LevelChunk {.impl: "chunkrefcount_get".} =
  self.chunk

proc deref(self: ChunkRefCount): LevelChunk {.impl: "chunkrefcount_deref".} =
  self.chunk

proc grab(self: var ChunkRefCount): LevelChunk {.impl: "chunkrefcount_grab".} =
  inc self.refCount
  self.chunk

proc release(self: var ChunkRefCount) {.impl: "chunkrefcount_release".} =
  dec self.refCount

proc getRefCount(self: ChunkRefCount): int32 {.impl: "chunkrefcount_getRefCount".} =
  self.refCount

proc getChunk(self: var ChunkRefCount): LevelChunk {.impl: "chunkrefcount_getChunk".} =
  self.chunk

proc getChunk(self: ChunkRefCount): LevelChunk {.impl: "chunkrefcount_getChunkV2".} =
  self.chunk

proc getChunkPtr(self: var ChunkRefCount): ptr LevelChunk {.impl: "chunkrefcount_getChunkPtr".} =
  addr self.chunk
