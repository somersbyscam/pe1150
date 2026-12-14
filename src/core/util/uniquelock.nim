import api

proc construct(self: var UniqueLock, mutex: var SharedMutex) {.impl: "uniquelock_construct".} =
  self.mutex = addr mutex
  self.owns = false
  sharedMutexLock(mutex)
  self.owns = true
