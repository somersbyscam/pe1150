import api

proc get(self: var StopwatchHandler, name: string): Stopwatch {.impl: "stopwatchhandler_get".} =
  let found = self.stopwatches.getOrDefault(name)
  if found != nil:
    return found

  result = newStopwatch()
  result.startTime = -1.0
  self.stopwatches[name] = result

proc clear(self: var StopwatchHandler, name: string) {.impl: "stopwatchhandler_clear".} =
  let found = self.stopwatches.getOrDefault(name)
  if found != nil:
    found.destruct()
  discard self.stopwatches.del(name)

proc clearAll(self: var StopwatchHandler) {.impl: "stopwatchhandler_clearAll".} =
  self.stopwatches.clear()

proc print(self: var StopwatchHandler) {.impl: "stopwatchhandler_print".} =
  for name, watch in self.stopwatches:
    watch.print(name)

proc printEvery(self: var StopwatchHandler, every: int32) {.impl: "stopwatchhandler_printEvery".} =
  let n = self.printCounter
  self.printCounter = n +% 1
  if every <= n +% 1:
    self.printCounter = 0
    self.print()
