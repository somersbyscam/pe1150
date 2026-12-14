import api

proc construct(self: var RakNetSimpleMutex) {.impl: "raknetsimplemutex_construct".} =
  threadMutexInit(addr self.hMutex)

proc init(self: var RakNetSimpleMutex) {.impl: "raknetsimplemutex_init".} =
  threadMutexInit(addr self.hMutex)

proc destruct(self: var RakNetSimpleMutex) {.impl: "raknetsimplemutex_destruct".} =
  threadMutexDestroy(addr self.hMutex)

proc lock(self: var RakNetSimpleMutex) {.impl: "raknetsimplemutex_lock".} =
  threadMutexLock(addr self.hMutex)

proc unlock(self: var RakNetSimpleMutex) {.impl: "raknetsimplemutex_unlock".} =
  threadMutexUnlock(addr self.hMutex)
