import api

proc set(self: var RangeIndices, start: int32, count: int32): int32 {.impl: "rangeindices_set".} =
  self.start = start
  self.count = count
  count +% start

proc getPolyCount(self: RangeIndices): int32 {.impl: "rangeindices_getPolyCount".} =
  self.count div 3
