import api
import worldcorehelpers

proc construct(self: PlayerChunkSource, player: Player, mainSource: ChunkSource, radius: int32, chunkCallback: proc (a0: LevelChunk) {.closure, raises: [].}) {.impl: "playerchunksource_construct".} =
  let self {.cursor.} = self
  construct(ChunkViewSource(self), mainSource, ChunkSourceLoadMode(1))
  self.player = player
  self.radius = radius
  self.suspended = false
  let lowest = cast[float32](0xff7fffff'u32)
  self.lastCenter = Vec3(x: lowest, y: lowest, z: lowest)
  self.chunkCallback = chunkCallback
  if self.chunkCallback == nil:
    self.chunkCallback = proc (chunk: LevelChunk) {.closure, raises: [].} =
      if int32(chunk.getState()) == 8:
        self.level.onNewChunkFor(self.player, chunk)

proc destruct(self: PlayerChunkSource) {.impl: "playerchunksource_destruct".} =
  self.parent.hintDiscardBatchBegin()
  gridClear(self.area)
  self.parent.hintDiscardBatchEnd()
  self.chunkCallback = nil
  ChunkViewSource_destruct(self)

proc getRadius(self: PlayerChunkSource): int32 {.impl: "playerchunksource_getRadius".} =
  self.radius

proc centerAt(self: PlayerChunkSource, pos: Vec3, minDistance: float32) {.impl: "playerchunksource_centerAt".} =
  if self.suspended:
    return
  let x = pos.x
  let z = pos.z
  if minDistance > 0.0'f32:
    let dx = self.lastCenter.x - x
    let dz = self.lastCenter.z - z
    let dist = (dz * dz + dx * dx) + self.lastCenter.y * self.lastCenter.y
    if not (dist >= minDistance * minDistance):
      return
  let center = initBlockPos(pos)
  if self.area.chunks.len != 0:
    let radius = self.radius
    let hi = BlockPos(x: center.x +% radius, y: 0, z: center.z +% radius)
    let lo = BlockPos(x: center.x -% radius, y: 0, z: center.z -% radius)
    self.parent.hintDiscardBatchBegin()
    gridMove(self.area, lo, hi)
    self.parent.hintDiscardBatchEnd()
  else:
    let callback = self.chunkCallback
    var add: proc (a0: var LevelChunk) {.closure, raises: [].}
    if callback != nil:
      add = proc (chunk: var LevelChunk) {.closure, raises: [].} =
        callback(chunk)
    var fresh = self.parent.getView(center, self.radius, self.loadMode, true, add)
    gridClear(self.area)
    self.area.destroy = fresh.destroy
    self.area.generate = fresh.generate
    self.area.add = fresh.add
    self.area.bounds = fresh.bounds
    self.area.circle = fresh.circle
    self.area.chunks = move(fresh.chunks)
    self.area.newChunks = move(fresh.newChunks)
  self.lastCenter = Vec3(x: x, y: 0.0'f32, z: z)

proc center(self: PlayerChunkSource, minDistance: float32) {.impl: "playerchunksource_center".} =
  self.centerAt(self.player.getPos(), minDistance)

proc setRadius(self: PlayerChunkSource, radius: int32) {.impl: "playerchunksource_setRadius".} =
  self.radius = radius
  self.centerAt(self.player.getPos(), 0.0'f32)

proc suspend(self: PlayerChunkSource) {.impl: "playerchunksource_suspend".} =
  self.suspended = true
  self.parent.hintDiscardBatchBegin()
  ChunkViewSource(self).clear()
  self.parent.hintDiscardBatchEnd()
