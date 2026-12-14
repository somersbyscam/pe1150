import api

proc construct(self: var RopePointsRef, points: var RopePoints, mutex: pointer) {.impl: "ropepointsref_construct".} =
  self.points = addr points
  self.mutex = mutex
  threadMutexLock(mutex)

proc destruct(self: var RopePointsRef) {.impl: "ropepointsref_destruct".} =
  threadMutexUnlock(self.mutex)
