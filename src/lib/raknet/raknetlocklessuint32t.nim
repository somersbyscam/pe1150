import api

proc construct(self: var RakNetLocklessUint32_t) {.impl: "raknetlocklessuint32t_construct".} =
  construct(self.lock)
  self.value = 0

proc construct(self: var RakNetLocklessUint32_t, a0: uint32) {.impl: "raknetlocklessuint32t_constructV2".} =
  construct(self.lock)
  self.value = a0

proc increment(self: var RakNetLocklessUint32_t): uint32 {.impl: "raknetlocklessuint32t_increment".} =
  self.lock.lock()
  let old = self.value
  self.value = old + 1
  self.lock.unlock()
  old + 1

proc decrement(self: var RakNetLocklessUint32_t): uint32 {.impl: "raknetlocklessuint32t_decrement".} =
  self.lock.lock()
  let old = self.value
  self.value = old - 1
  self.lock.unlock()
  old - 1
