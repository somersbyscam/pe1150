import api

proc construct(self: Stopwatch) {.impl: "stopwatch_construct".} =
  self.count = 0
  self.printCounter = 0
  self.startTime = -1.0
  self.total = 0.0
  self.max = 0.0

proc destruct(self: Stopwatch) {.impl: "stopwatch_destruct".} =
  discard

proc stop(self: Stopwatch): float64 {.impl: "stopwatch_stop".} =
  if zfNe(self.startTime, -1.0):
    let elapsed = getTimeS() - self.startTime
    self.last = elapsed
    if elapsed > self.max:
      self.max = elapsed
    result = elapsed + self.total
    self.total = result
    self.startTime = -1.0
    self.count = self.count +% 1

proc getLast(self: Stopwatch): float64 {.impl: "stopwatch_getLast".} =
  self.last

proc getMax(self: Stopwatch): float64 {.impl: "stopwatch_getMax".} =
  self.max

proc reset(self: Stopwatch) {.impl: "stopwatch_reset".} =
  self.startTime = -1.0
  self.total = 0.0
  self.max = 0.0

proc start(self: Stopwatch) {.impl: "stopwatch_start".} =
  self.startTime = getTimeS()

proc stopContinue(self: Stopwatch): float64 {.impl: "stopwatch_stopContinue".} =
  if zfNe(self.startTime, -1.0):
    let now = getTimeS()
    let elapsed = now - self.startTime
    self.last = elapsed
    if elapsed > self.max:
      self.max = elapsed
    result = elapsed + self.total
    self.total = result
    self.startTime = now
    self.count = self.count +% 1

proc getTotal(self: Stopwatch): float64 {.impl: "stopwatch_getTotal".} =
  self.total

proc getCount(self: Stopwatch): int32 {.impl: "stopwatch_getCount".} =
  self.count

proc printEvery(self: Stopwatch, every: int32, prefix: string) {.impl: "stopwatch_printEvery".} =
  self.printCounter = self.printCounter +% 1
  if every <= self.printCounter:
    self.printCounter = 0
    self.print(prefix)

proc print(self: Stopwatch, prefix: string) {.impl: "stopwatch_print".} =
  if self.count == 0:
    return
