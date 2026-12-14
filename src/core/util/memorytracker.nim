import api

proc construct(self: MemoryTracker, name: string, parent: MemoryTracker) {.impl: "memorytracker_construct".} =
  discard

proc destruct(self: MemoryTracker) {.impl: "memorytracker_destruct".} =
  discard

proc memoryStats(T: typedesc[MemoryTracker]) {.impl: "memorytracker_memoryStats".} =
  discard
