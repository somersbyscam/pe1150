import api

proc construct(self: StopwatchNLast, n: int32) {.impl: "stopwatchnlast_construct".} =
  construct(Stopwatch(self))
  self.n = n
  self.index = 0
  self.sum = 0.0
  self.inner = newStopwatch()
  self.samples = newSeq[float64](max(int(n), 0))

proc destruct(self: StopwatchNLast) {.impl: "stopwatchnlast_destruct".} =
  discard

proc stop(self: StopwatchNLast): float64 {.impl: "stopwatchnlast_stop".} =
  var sample: float64
  if zfEq(self.startTime, -1.0):
    sample = self.last
  else:
    sample = getTimeS() - self.startTime
    self.last = sample
    if sample > self.max:
      self.max = sample
    result = self.total + sample
    self.total = result
    self.startTime = -1.0
    self.count = self.count +% 1
  let old = self.samples[self.index]
  var next = self.index + 1
  if next == self.n:
    next = 0
  self.index = next
  self.samples[next] = sample
  self.sum = (sample - old) + self.sum

proc print(self: StopwatchNLast, prefix: string) {.impl: "stopwatchnlast_print".} =
  discard
