import api

proc reset(self: var BlockQueue) {.impl: "blockqueue_reset".} =
  self.indexCount = 0
  self.size = 0

proc add(self: var BlockQueue, pos: BlockPos) {.impl: "blockqueue_add".} =
  let i = self.size
  self.size = i + 1
  self.positions[i] = pos

proc empty(self: var BlockQueue): bool {.impl: "blockqueue_empty".} =
  self.size == 0

proc begin(self: var BlockQueue): BlockQueueIterator {.impl: "blockqueue_begin".} =
  BlockQueueIterator(index: 0, queue: addr self)

proc `end`(self: var BlockQueue): BlockQueueIterator {.impl: "blockqueue_end".} =
  BlockQueueIterator(index: self.size, queue: addr self)

proc getSize(self: BlockQueue): int32 {.impl: "blockqueue_getSize".} =
  self.size

proc getIndexCount(self: BlockQueue): int32 {.impl: "blockqueue_getIndexCount".} =
  self.indexCount

proc setIndexCount(self: var BlockQueue, count: int32) {.impl: "blockqueue_setIndexCount".} =
  self.indexCount = count

proc getQueue(self: var BlockQueue): ptr array[4096, BlockPos] {.impl: "blockqueue_getQueue".} =
  addr self.positions

proc `!=`(self: BlockQueueIterator, other: BlockQueueIterator): bool {.impl: "blockqueue_operator".} =
  self.index != other.index or self.queue != other.queue

proc construct(self: var BlockQueueIterator, queue: var BlockQueue, index: int32) {.impl: "blockqueue_construct".} =
  self.index = index
  self.queue = addr queue

proc incr(self: var BlockQueueIterator) {.impl: "blockqueue_incr".} =
  inc self.index

proc `*`(self: var BlockQueueIterator): ptr BlockPos {.impl: "blockqueue_operatorV2".} =
  addr self.queue.positions[self.index]
