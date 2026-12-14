import api

proc clearPointers(self: var TouchPointResults) {.impl: "touchpointresults_clearPointers".} =
  self.points.setLen(0)

proc addPointer(self: var TouchPointResults, id: int32, state: TouchState, x: float32, y: float32, a4: bool, a5: bool) {.impl: "touchpointresults_addPointer".} =
  self.points.add TouchPoint(id: id, state: state, x: x, y: y, unk10: a5, unk14: (if a4: 1 else: 2))
