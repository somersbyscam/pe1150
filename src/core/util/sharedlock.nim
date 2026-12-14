import api

proc construct(self: var SharedLock, mutex: var SharedMutex) {.impl: "sharedlock_construct".} =
  self.mutex = addr mutex
  self.owns = true
  sharedMutexLockShared(mutex)
