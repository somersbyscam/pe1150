import api

proc construct(self: EmptyChunkSource, dimension: Dimension) {.impl: "emptychunksource_construct".} =
  construct(ChunkSource(self), dimension, 16)

proc requestChunk(self: EmptyChunkSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "emptychunksource_requestChunk".} =
  if int32(mode) != 0:
    return newLevelChunk(self.dimension, pos, false)
  nil

proc loadChunk(self: EmptyChunkSource, chunk: LevelChunk, forceImmediateReplacementDataLoad: bool) {.impl: "emptychunksource_loadChunk".} =
  chunk.setFinalized(LevelChunkFinalization(2))
  chunk.setSaved()
  discard chunk.changeState(ChunkState(1), ChunkState(8))

proc postProcess(self: EmptyChunkSource, view: ChunkViewSource): bool {.impl: "emptychunksource_postProcess".} =
  true

proc destruct(self: EmptyChunkSource) {.impl: "emptychunksource_destruct".} =
  ChunkSource_destruct(self)
