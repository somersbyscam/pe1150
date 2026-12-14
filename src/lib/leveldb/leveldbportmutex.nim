import api

proc construct(self: var LeveldbPortMutex) {.impl: "leveldbportmutex_construct".} =
  threadMutexInit(addr self.mu)

proc destruct(self: var LeveldbPortMutex) {.impl: "leveldbportmutex_destruct".} =
  threadMutexDestroy(addr self.mu)

proc lock(self: var LeveldbPortMutex) {.impl: "leveldbportmutex_lock".} =
  threadMutexLock(addr self.mu)

proc unlock(self: var LeveldbPortMutex) {.impl: "leveldbportmutex_unlock".} =
  threadMutexUnlock(addr self.mu)
