import api

proc rakSleep(T: typedesc[RakNet], a0: uint32) {.impl: "raknetraksleep_rakSleep".} =
  var sec, usec: int32
  timeOfDay(sec, usec)
  var tsSec = sec +% int32(a0 div 1000)
  var tsNsec = usec *% 1000 +% int32((a0 mod 1000) * 1000000)
  if 999999999 < tsNsec:
    tsNsec = tsNsec +% -1000000000
    tsSec = tsSec +% 1
  threadMutexLock(addr RakNet.fakeMutex)
  discard threadCondTimedWait(addr RakNet.fakeCond, addr RakNet.fakeMutex, tsSec, tsNsec)
  threadMutexUnlock(addr RakNet.fakeMutex)
