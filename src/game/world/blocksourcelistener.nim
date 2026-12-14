import api

proc onSourceCreated(self: BlockSourceListener, source: BlockSource) {.impl: "blocksourcelistener_onSourceCreated".} =
  discard

proc onSourceDestroyed(self: BlockSourceListener, source: BlockSource) {.impl: "blocksourcelistener_onSourceDestroyed".} =
  discard

proc onAreaChanged(self: BlockSourceListener, source: BlockSource, min: BlockPos, max: BlockPos) {.impl: "blocksourcelistener_onAreaChanged".} =
  discard

proc onBlockChanged(self: BlockSourceListener, source: BlockSource, pos: BlockPos, blk: FullBlock, old: FullBlock, flags: int32, placer: Entity) {.impl: "blocksourcelistener_onBlockChanged".} =
  discard

proc onBrightnessChanged(self: BlockSourceListener, source: BlockSource, pos: BlockPos) {.impl: "blocksourcelistener_onBrightnessChanged".} =
  self.onAreaChanged(source, pos, pos)

proc onBlockEntityChanged(self: BlockSourceListener, source: BlockSource, blockEntity: BlockEntity) {.impl: "blocksourcelistener_onBlockEntityChanged".} =
  discard

proc onEntityChanged(self: BlockSourceListener, source: BlockSource, entity: Entity) {.impl: "blocksourcelistener_onEntityChanged".} =
  discard

proc onBlockEvent(self: BlockSourceListener, source: BlockSource, x: int32, y: int32, z: int32, b0: int32, b1: int32) {.impl: "blocksourcelistener_onBlockEvent".} =
  discard

proc destruct(self: BlockSourceListener) {.impl: "blocksourcelistener_destruct".} =
  discard

proc onBlockEntityRemoved(self: BlockSourceListener, source: BlockSource, blockEntity: BlockEntity): BlockEntity {.impl: "blocksourcelistener_onBlockEntityRemoved".} =
  blockEntity
