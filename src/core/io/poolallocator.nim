import api

proc construct(self: PoolAllocator, blockSize: int32) {.impl: "poolallocator_construct".} =
  construct(MemoryTracker(self), "Pool " & Util.toNiceString(blockSize) & "B", nil)
  self.blockSize = blockSize
  self.threadId = threadSelf()
  self.freeBlocks = @[]
  self.blockCount = 0
  self.mutex = 0

proc destruct(self: PoolAllocator) {.impl: "poolallocator_destruct".} =
  for item in self.freeBlocks:
    if item != nil:
      dealloc(item)
  self.freeBlocks.setLen(0)

proc get(self: PoolAllocator): pointer {.impl: "poolallocator_get".} =
  threadMutexLock(addr self.mutex)
  if self.freeBlocks.len == 0:
    result = alloc(int(self.blockSize))
    inc self.blockCount
  else:
    result = self.freeBlocks[0]
    self.freeBlocks.delete(0)
  threadMutexUnlock(addr self.mutex)

proc release(self: PoolAllocator, p: pointer) {.impl: "poolallocator_release".} =
  threadMutexLock(addr self.mutex)
  self.freeBlocks.add p
  threadMutexUnlock(addr self.mutex)

proc trim(self: PoolAllocator): bool {.impl: "poolallocator_trim".} =
  threadMutexLock(addr self.mutex)
  while self.freeBlocks.len != 0:
    if self.freeBlocks[0] != nil:
      dealloc(self.freeBlocks[0])
    self.freeBlocks.delete(0)
    dec self.blockCount
    result = true
  threadMutexUnlock(addr self.mutex)

proc getStats(self: PoolAllocator): MemoryTrackerStats {.impl: "poolallocator_getStats".} =
  MemoryTrackerStats(bytes: self.blockSize *% self.blockCount, count: self.blockCount)
