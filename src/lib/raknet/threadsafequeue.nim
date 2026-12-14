import api

proc clear(self: var DataStructuresThreadsafeAllocatingQueue[RakNetRakPeerBufferedCommandStruct], a0: cstring, a1: uint32) {.impl: "datastructuresthreadsafeallocatingqueue_clear".} =
  clear[RakNetRakPeerBufferedCommandStruct](self, a0, a1, 0xdc)

proc clear(self: var DataStructuresThreadsafeAllocatingQueue[RakNetRakPeerSocketQueryOutput], a0: cstring, a1: uint32) {.impl: "datastructuresthreadsafeallocatingqueue_clearV2".} =
  clear[RakNetRakPeerSocketQueryOutput](self, a0, a1, 0x10)

proc destruct(self: var DataStructuresThreadsafeAllocatingQueue[RakSystemAddress]) {.impl: "datastructuresthreadsafeallocatingqueue_destruct".} =
  destruct(self.queueMutex)
  if self.queue.allocationSize != 0 and not self.queue.queueArray.isNil:
    rakDeleteArray(self.queue.queueArray)
  destruct(self.memoryPoolMutex)

  if 0 < self.memoryPool.availablePagesSize:
    var page = self.memoryPool.availablePages
    while true:
      rakFreeEx(page.availableStack, rakDsMemoryPoolFile, 0x5b)
      rakFreeEx(page.blockMemory, rakDsMemoryPoolFile, 0x5b)
      let nextPage = page.next
      let first = self.memoryPool.availablePages
      rakFreeEx(page, rakDsMemoryPoolFile, 0x5b)
      page = nextPage
      if nextPage == first:
        break
  if 0 < self.memoryPool.unavailablePagesSize:
    var page = self.memoryPool.unavailablePages
    while true:
      rakFreeEx(page.availableStack, rakDsMemoryPoolFile, 0x5b)
      rakFreeEx(page.blockMemory, rakDsMemoryPoolFile, 0x5b)
      let nextPage = page.next
      let first = self.memoryPool.unavailablePages
      rakFreeEx(page, rakDsMemoryPoolFile, 0x5b)
      page = nextPage
      if nextPage == first:
        break
  self.memoryPool.availablePagesSize = 0
  self.memoryPool.unavailablePagesSize = 0

proc clear(self: var DataStructuresThreadsafeAllocatingQueue[RakPacket], a0: cstring, a1: uint32) {.impl: "datastructuresthreadsafeallocatingqueue_clearV3".} =
  clear[RakPacket](self, a0, a1, 0xa4)

proc clear(self: var DataStructuresThreadsafeAllocatingQueue[RakSystemAddress], a0: cstring, a1: uint32) {.impl: "datastructuresthreadsafeallocatingqueue_clearV4".} =
  clear[RakSystemAddress](self, a0, a1, 0x88)

proc clear(self: var DataStructuresThreadsafeAllocatingQueue[ptr RakNetRemoteClient], a0: cstring, a1: uint32) {.impl: "datastructuresthreadsafeallocatingqueue_clearV5".} =
  clear[ptr RakNetRemoteClient](self, a0, a1, 8)
