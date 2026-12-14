import api
import worldcorehelpers

proc construct(self: ChunkViewSource, parent: ChunkSource, mode: ChunkSourceLoadMode) {.impl: "chunkviewsource_construct".} =
  construct(ChunkSource(self), parent)
  self.loadMode = mode
  self.area = ChunkGridArea()

proc getExistingChunk(self: ChunkViewSource, pos: ChunkPos): LevelChunk {.impl: "chunkviewsource_getExistingChunk".} =
  let b = addr self.area.bounds
  if self.area.chunks.len != 0 and 0 < b.area:
    if b.min.x <= pos.x and pos.x <= b.max.x and b.min.y < 1 and -1 < b.max.y:
      if b.min.z <= pos.z and pos.z <= b.max.z:
        return self.area.chunks[(pos.x - b.min.x) + (pos.z - b.min.z) * b.dim.x - b.area * b.min.y]
  nil

proc move(self: ChunkViewSource, min: BlockPos, max: BlockPos) {.impl: "chunkviewsource_move".} =
  let mn = BlockPos(x: min.x, y: 0, z: min.z)
  let mx = BlockPos(x: max.x, y: 0, z: max.z)
  if self.area.bounds.side == 0:
    var fresh = self.parent.getView(mn, mx, self.loadMode, false, nil)
    gridClear(self.area)
    self.area.destroy = fresh.destroy
    self.area.generate = fresh.generate
    self.area.add = fresh.add
    self.area.bounds = fresh.bounds
    self.area.circle = fresh.circle
    self.area.chunks = move(fresh.chunks)
    self.area.newChunks = move(fresh.newChunks)
  else:
    gridMove(self.area, mn, mx)

proc move(self: ChunkViewSource, center: BlockPos, radius: int32) {.impl: "chunkviewsource_moveV2".} =
  self.move(BlockPos(x: center.x - radius, y: center.y - radius, z: center.z - radius),
    BlockPos(x: center.x + radius, y: center.y + radius, z: center.z + radius))

proc clear(self: ChunkViewSource) {.impl: "chunkviewsource_clear".} =
  gridClear(self.area)

proc getArea(self: ChunkViewSource): ptr ChunkGridArea {.impl: "chunkviewsource_getArea".} =
  addr self.area

proc destruct(self: ChunkViewSource) {.impl: "chunkviewsource_destruct".} =
  gridClear(self.area)
  self.area.add = nil
  self.area.generate = nil
  self.area.destroy = nil
  ChunkSource_destruct(self)
