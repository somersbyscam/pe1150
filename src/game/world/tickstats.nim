import api
import std/locks

var countsLock: Lock
initLock(countsLock)

proc publishCounts*(level: Level) =
  withLock countsLock:
    level.lastTickCounts = level.tickCounts

proc readCounts*(level: Level): TickCounts =
  withLock countsLock:
    result = level.lastTickCounts
