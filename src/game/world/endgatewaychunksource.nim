import api
import worldcorehelpers

proc construct(self: EndGatewayChunkSource, parent: ChunkSource, entryPos: BlockPos, exitOrigin: BlockPos, radius: int32) {.impl: "endgatewaychunksource_construct".} =
  construct(ChunkViewSource(self), parent, ChunkSourceLoadMode(1))
  self.entryPos = entryPos
  self.exitOrigin = exitOrigin
  self.radius = radius
  var fresh = self.parent.getView(self.exitOrigin, radius, self.loadMode, true, nil)
  gridClear(self.area)
  self.area.destroy = fresh.destroy
  self.area.generate = fresh.generate
  self.area.add = fresh.add
  self.area.bounds = fresh.bounds
  self.area.circle = fresh.circle
  self.area.chunks = move(fresh.chunks)
  self.area.newChunks = move(fresh.newChunks)

proc destruct(self: EndGatewayChunkSource) {.impl: "endgatewaychunksource_destruct".} =
  self.parent.hintDiscardBatchBegin()
  gridClear(self.area)
  self.parent.hintDiscardBatchEnd()
  ChunkViewSource_destruct(self)

proc getEntryPos(self: EndGatewayChunkSource): BlockPos {.impl: "endgatewaychunksource_getEntryPos".} =
  self.entryPos

proc getExitOrigin(self: EndGatewayChunkSource): BlockPos {.impl: "endgatewaychunksource_getExitOrigin".} =
  self.exitOrigin

proc getRadius(self: EndGatewayChunkSource): int32 {.impl: "endgatewaychunksource_getRadius".} =
  self.radius
