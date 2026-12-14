import api

const cachedDataNeighbors: array[9, ChunkPos] = [ChunkPos(x: 0, z: 0), ChunkPos(x: -1, z: -1), ChunkPos(x: 0, z: -1),
  ChunkPos(x: 1, z: -1), ChunkPos(x: -1, z: 0), ChunkPos(x: 1, z: 0), ChunkPos(x: -1, z: 1), ChunkPos(x: 0, z: 1),
  ChunkPos(x: 1, z: 1)]

proc getExistingChunk(self: NetworkChunkSource, pos: ChunkPos): LevelChunk {.impl: "networkchunksource_getExistingChunk".} =
  let held = self.chunkMap.getPtr(pos)
  if held.isNil:
    return nil
  held[].get()

proc construct(self: NetworkChunkSource, dimension: Dimension) {.impl: "networkchunksource_construct".} =
  construct(ChunkSource(self), dimension, 0x10)

  self.appPlatformListener = newAppPlatformListener()
  self.incomingChunks = initHashMap[ChunkPos, LevelChunk](10)
  self.chunkMap = initHashMap[ChunkPos, ChunkRefCount](10)

proc requestChunk(self: NetworkChunkSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "networkchunksource_requestChunk".} =
  let held = self.chunkMap.getPtr(pos)
  if not held.isNil:
    return held[].grab()
  var chunk: LevelChunk
  if pos in self.incomingChunks:
    chunk = self.incomingChunks.getOrDefault(pos)
    self.incomingChunks.del(pos)
  else:
    if int32(mode) == 0:
      return nil
    chunk = newLevelChunk(self.dimension, pos, false)
  var fresh: ChunkRefCount
  construct2(fresh, chunk, 1)
  self.chunkMap[pos] = fresh
  self.chunkMap.getPtr(pos)[].get()

proc releaseChunk(self: NetworkChunkSource, chunk: LevelChunk): bool {.impl: "networkchunksource_releaseChunk".} =
  let pos = chunk.getPosition()
  let held = self.chunkMap.getPtr(pos)
  if held.isNil:
    return false
  held[].release()
  if held.refCount != 0:
    return false
  self.level.onChunkDiscarded(held[].getChunk())
  if not self.parent.isNil:
    self.parent.acquireDiscarded(held[].getChunkPtr()[])
  destruct(held[])
  self.chunkMap.del(pos)
  true

proc getStoredChunks(self: NetworkChunkSource): ptr HashMap[ChunkPos, ChunkRefCount] {.impl: "networkchunksource_getStoredChunks".} =
  addr self.chunkMap

proc getStoredChunks2(self: NetworkChunkSource): ptr HashMap[ChunkPos, ChunkRefCount] {.impl: "networkchunksource_getStoredChunks2".} =
  addr self.chunkMap

proc acquireDiscarded(self: NetworkChunkSource, chunk: var LevelChunk) {.impl: "networkchunksource_acquireDiscarded".} =
  let pos = chunk.getPosition()
  let held = self.chunkMap.getPtr(pos)
  if not held.isNil:
    discard held[].grab()
    chunk = nil
    return
  var fresh: ChunkRefCount
  construct2(fresh, chunk, 1)
  self.chunkMap[pos] = fresh

proc getIncomingChunk(self: NetworkChunkSource, pos: ChunkPos): LevelChunk {.impl: "networkchunksource_getIncomingChunk".} =
  result = self.getExistingChunk(pos)
  if result.isNil:
    let old = self.incomingChunks.getOrDefault(pos)
    result = newLevelChunk(self.dimension, pos, false)
    self.incomingChunks[pos] = result
    if not old.isNil:
      old.destruct()

proc onLowMemory(self: NetworkChunkSource) {.impl: "networkchunksource_onLowMemory".} =
  discard

proc updateCachedData(self: NetworkChunkSource, chunk: LevelChunk) {.impl: "networkchunksource_updateCachedData".} =
  let chunk {.cursor.} = chunk
  let source {.cursor.} = self
  self.getDimension().taskGroup.queue(
    proc (): bool {.closure, raises: [].} =
      for off in cachedDataNeighbors:
        let p = chunk.getPosition()
        let held = source.chunkMap.getPtr(ChunkPos(x: off.x + p.x, z: off.z + p.z))
        if held.isNil:
          return false
        if (int32(held[].deref().getState()) and 0xff) <= 1:
          return false
      true,
    proc () {.closure, raises: [].} =
      discard chunk.tryChangeState(ChunkState(2), ChunkState(8))
      chunk.cachedDataState = 0
      source.fireChunkLoaded(chunk),
    self.getChunkPriority(chunk) + 0x20, -1)

proc destruct(self: NetworkChunkSource) {.impl: "networkchunksource_destruct".} =
  for k, v in self.chunkMap.mpairs:
    destruct(v)
  self.chunkMap.clear()
  for k, v in self.incomingChunks.mpairs:
    if not v.isNil:
      v.destruct()
  self.incomingChunks.clear()
  if not self.appPlatformListener.isNil:
    AppPlatformListener_destruct(self.appPlatformListener)
    self.appPlatformListener = nil
  ChunkSource_destruct(self)
