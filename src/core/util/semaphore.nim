import api

proc construct(self: var Semaphore, async: bool) {.impl: "semaphore_construct".} =
  self.async = async
  self.mutex = 0
  self.cond = 0
  self.count = 0

proc notify(self: var Semaphore) {.impl: "semaphore_notify".} =
  if self.async:
    threadMutexLock(addr self.mutex)
  discard threadAtomicAdd(addr self.count, 1)
  threadCondSignal(addr self.cond)
  if self.async:
    threadMutexUnlock(addr self.mutex)

proc wait(self: var Semaphore) {.impl: "semaphore_wait".} =
  threadMutexLock(addr self.mutex)
  while self.count == 0:
    discard threadCondWait(addr self.cond, addr self.mutex)
  discard threadAtomicAdd(addr self.count, -1)
  threadMutexUnlock(addr self.mutex)
