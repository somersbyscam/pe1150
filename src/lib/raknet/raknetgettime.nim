import api

proc rakElapsedUs(): uint64 {.raises: [].} =
  var sec, usec: int32
  if not RakNet.initialTimeSet:
    timeOfDay(sec, usec)
    RakNet.initialTimeSet = true
    RakNet.initialTime = cast[uint64](int64(sec) *% 1000000 +% int64(usec))
  timeOfDay(sec, usec)
  cast[uint64](int64(sec) *% 1000000 +% int64(usec)) - RakNet.initialTime

proc getTime(T: typedesc[RakNet]): uint64 {.impl: "raknetgettime_getTime".} =
  rakElapsedUs() div 1000

proc getTimeUS(T: typedesc[RakNet]): uint64 {.impl: "raknetgettime_getTimeUS".} =
  rakElapsedUs()

proc getTimeMS(T: typedesc[RakNet]): uint64 {.impl: "raknetgettime_getTimeMS".} =
  rakElapsedUs() div 1000

proc getTimeUS_Linux(T: typedesc[RakNet]): uint64 {.impl: "raknetgettime_getTimeUSLinux".} =
  rakElapsedUs()

proc greaterThan(T: typedesc[RakNet], a0: uint64, a1: uint64): bool {.impl: "raknetgettime_greaterThan".} =
  a0 != a1 and (a1 - a0) > 0x7fffffffffffffff'u64

proc lessThan(T: typedesc[RakNet], a0: uint64, a1: uint64): bool {.impl: "raknetgettime_lessThan".} =
  a0 != a1 and (a1 - a0) < 0x7fffffffffffffff'u64
