import api

proc insideLimit(self: WorldLimitChunkSource, pos: ChunkPos): bool =
  let b = addr self.limitArea
  not (b.area < 1 or pos.x < b.min.x or b.max.x < pos.x or 0 < b.min.y or b.max.y < 0 or pos.z < b.min.z or
    b.max.z < pos.z)

proc construct(self: WorldLimitChunkSource, parent: ChunkSource, origin: BlockPos) {.impl: "worldlimitchunksource_construct".} =
  construct2(ChunkSource(self), parent)
  self.borrowedChunks = @[]
  self.invisibleWallChunk = nil
  let center = initChunkPos(origin)
  let lo = initBlockPos(ChunkPos(x: center.x - 8, z: center.z - 8), 0)
  let hi = initBlockPos(ChunkPos(x: center.x + 7, z: center.z + 7), 0)
  self.limitArea.min = Pos(x: ashr(lo.x, 4), y: 0, z: ashr(lo.z, 4))
  self.limitArea.max = Pos(x: ashr(hi.x, 4), y: 0, z: ashr(hi.z, 4))
  self.limitArea.dim = Pos(x: self.limitArea.max.x - self.limitArea.min.x + 1, y: 1,
    z: self.limitArea.max.z - self.limitArea.min.z + 1)
  self.limitArea.area = self.limitArea.dim.z *% self.limitArea.dim.x
  self.limitArea.volume = self.limitArea.area
  self.limitArea.side = 0x10
  self.invisibleWallChunk = newLevelChunk(self.dimension, ChunkPos.INVALID, true)
  let height = int(self.getDimension().height)
  var ids = newSeq[uint8](height * 0x100)
  for i in 0 ..< ids.len:
    ids[i] = Block.mInvisibleBedrock.blockId.value
  var span: Buffer_span_BlockID
  if ids.len != 0:
    span.data = addr ids[0]
    span.dataEnd = cast[ptr uint8](cast[uint](addr ids[0]) + uint(ids.len))
  self.invisibleWallChunk.setAllBlockIDs(span, self.getDimension().height)
  discard self.invisibleWallChunk.changeState(ChunkState(0), ChunkState(8))
  var x = self.limitArea.min.x
  var n = 0'i32
  while true:
    var z = self.limitArea.min.z
    while true:
      while true:
        if self.limitArea.volume == n:
          return
        self.borrowedChunks.add unowned(self.parent.requestChunk(ChunkPos(x: x, z: z), ChunkSourceLoadMode(1)))
        inc n
        let more = x < self.limitArea.max.x
        inc x
        if not more:
          break
      x = self.limitArea.min.x
      let more = z < self.limitArea.max.z
      inc z
      if not more:
        break

proc destruct(self: WorldLimitChunkSource) {.impl: "worldlimitchunksource_destruct".} =
  for chunk in self.borrowedChunks:
    discard self.parent.releaseChunk(chunk)
  if self.invisibleWallChunk != nil:
    self.invisibleWallChunk.destruct()
  self.invisibleWallChunk = nil
  self.borrowedChunks.setLen(0)
  ChunkSource_destruct(self)

proc requestChunk(self: WorldLimitChunkSource, pos: ChunkPos, mode: ChunkSourceLoadMode): LevelChunk {.impl: "worldlimitchunksource_requestChunk".} =
  if not self.insideLimit(pos):
    return self.invisibleWallChunk
  self.parent.requestChunk(pos, mode)

proc getExistingChunk(self: WorldLimitChunkSource, pos: ChunkPos): LevelChunk {.impl: "worldlimitchunksource_getExistingChunk".} =
  if not self.insideLimit(pos):
    return self.invisibleWallChunk
  self.parent.getExistingChunk(pos)

proc releaseChunk(self: WorldLimitChunkSource, chunk: LevelChunk): bool {.impl: "worldlimitchunksource_releaseChunk".} =
  if self.invisibleWallChunk == chunk:
    return false
  self.parent.releaseChunk(chunk)
