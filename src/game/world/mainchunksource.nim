import api

proc construct(self: MainChunkSource, parent: ChunkSource) {.impl: "mainchunksource_construct".} =
  construct2(ChunkSource(self), parent)
  self.chunkMap = initHashMap[ChunkPos, ChunkRefCount](10)

proc destruct(self: MainChunkSource) {.impl: "mainchunksource_destruct".} =
  for k, v in self.chunkMap.mpairs:
    destruct(v)
  self.chunkMap.clear()
  ChunkSource_destruct(self)

proc requestChunk(self: MainChunkSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "mainchunksource_requestChunk".} =
  let held = self.chunkMap.getPtr(pos)
  if not held.isNil:
    return held[].grab()
  let chunk = self.parent.requestChunk(pos, mode)
  if chunk.isNil:
    return nil
  var fresh: ChunkRefCount
  construct(fresh, chunk, 1)
  self.chunkMap[pos] = fresh
  chunk

proc releaseChunk(self: MainChunkSource, chunk: LevelChunk): bool {.impl: "mainchunksource_releaseChunk".} =
  let pos = chunk.getPosition()
  let held = self.chunkMap.getPtr(pos)
  if held.isNil:
    return false
  held[].release()
  if held.refCount != 0:
    return false
  self.level.onChunkDiscarded(held[].getChunk())
  self.parent.acquireDiscarded(held[].getChunkPtr()[])
  destruct(held[])
  self.chunkMap.del(pos)
  true

proc getStoredChunks(self: MainChunkSource): ptr HashMap[ChunkPos, ChunkRefCount] {.impl: "mainchunksource_getStoredChunks".} =
  addr self.chunkMap

proc getStoredChunks2(self: MainChunkSource): ptr HashMap[ChunkPos, ChunkRefCount] {.impl: "mainchunksource_getStoredChunks2".} =
  addr self.chunkMap

proc getExistingChunk(self: MainChunkSource, pos: ChunkPos): LevelChunk {.impl: "mainchunksource_getExistingChunk".} =
  let held = self.chunkMap.getPtr(pos)
  if held.isNil:
    return nil
  held[].get()

proc acquireDiscarded(self: MainChunkSource, chunk: var LevelChunk) {.impl: "mainchunksource_acquireDiscarded".} =
  let pos = chunk.getPosition()
  let held = self.chunkMap.getPtr(pos)
  if not held.isNil:
    discard held[].grab()
    chunk = nil
    return
  var fresh: ChunkRefCount
  construct2(fresh, chunk, 1)
  self.chunkMap[pos] = fresh

proc findNearestFeature(self: MainChunkSource, feature: StructureFeatureType, region: BlockSource, pos: BlockPos, output: var BlockPos): bool {.impl: "mainchunksource_findNearestFeature".} =
  self.parent.findNearestFeature(feature, region, pos, output)
