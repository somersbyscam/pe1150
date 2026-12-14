import api

proc max(T: typedesc[DirtyTicksCounter]): DirtyTicksCounter {.impl: "dirtytickscounter_max".} =
  DirtyTicksCounter(totalTime: high(int32), lastChange: high(int32))

proc construct(self: var DirtyTicksCounter) {.impl: "dirtytickscounter_construct".} =
  self.totalTime = low(int32)
  self.lastChange = 0

proc reset(self: var DirtyTicksCounter) {.impl: "dirtytickscounter_reset".} =
  self.totalTime = low(int32)
  self.lastChange = 0

proc touch(self: var DirtyTicksCounter) {.impl: "dirtytickscounter_touch".} =
  if self.totalTime < 0:
    self.totalTime = 0
  self.lastChange = self.totalTime

proc incr(self: var DirtyTicksCounter) {.impl: "dirtytickscounter_incr".} =
  if self.totalTime != high(int32):
    inc self.totalTime

proc getTicksSinceLastChange(self: DirtyTicksCounter): int32 {.impl: "dirtytickscounter_getTicksSinceLastChange".} =
  self.totalTime -% self.lastChange

proc getTotalDirtyTicks(self: DirtyTicksCounter): int32 {.impl: "dirtytickscounter_getTotalDirtyTicks".} =
  self.totalTime
