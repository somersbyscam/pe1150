import api

proc getInstance(T: typedesc[RakNetRakPeerInterface]): RakNetRakPeer {.impl: "raknetrakpeerinterface_getInstance".} =
  newRakNetRakPeer()

proc destroyInstance(T: typedesc[RakNetRakPeerInterface], a0: RakNetRakPeerInterface) {.impl: "raknetrakpeerinterface_destroyInstance".} =
  if a0 != nil:
    a0.destruct()

proc get64BitUniqueRandomNumber(T: typedesc[RakNetRakPeerInterface]): uint64 {.impl: "raknetrakpeerinterface_get64BitUniqueRandomNumber".} =
  var sec, usec: int32
  timeOfDay(sec, usec)
  cast[uint64](int64(sec *% 1000000 +% usec))
