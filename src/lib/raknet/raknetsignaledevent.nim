import api

proc construct(self: var RakNetSignaledEvent) {.impl: "raknetsignaledevent_construct".} =
  construct(self.isSignaledMutex)
  self.isSignaled = false

proc destruct(self: var RakNetSignaledEvent) {.impl: "raknetsignaledevent_destruct".} =
  destruct(self.isSignaledMutex)

proc initEvent(self: var RakNetSignaledEvent) {.impl: "raknetsignaledevent_initEvent".} =
  threadCondInit(addr self.eventList)
  threadMutexAttrInit(addr self.attr)
  threadMutexInit(addr self.hMutex, addr self.attr)

proc closeEvent(self: var RakNetSignaledEvent) {.impl: "raknetsignaledevent_closeEvent".} =
  threadCondDestroy(addr self.eventList)
  threadMutexDestroy(addr self.hMutex)
  threadMutexAttrDestroy(addr self.attr)

proc setEvent(self: var RakNetSignaledEvent) {.impl: "raknetsignaledevent_setEvent".} =
  self.isSignaledMutex.lock()
  self.isSignaled = true
  self.isSignaledMutex.unlock()
  threadCondBroadcast(addr self.eventList)

proc waitOnEvent(self: var RakNetSignaledEvent, a0: int32) {.impl: "raknetsignaledevent_waitOnEvent".} =
  var timeoutMs = a0
  self.isSignaledMutex.lock()
  if not self.isSignaled:
    self.isSignaledMutex.unlock()
    var sec, usec: int32
    timeOfDay(sec, usec)
    var tsSec = sec
    var tsNsec = usec *% 1000
    while 30 < timeoutMs:
      var next = tsNsec +% 30000000
      if 999999999 < tsNsec +% 30000000:
        tsSec = tsSec +% 1
        next = tsNsec +% -970000000
      tsNsec = next
      threadMutexLock(addr self.hMutex)
      discard threadCondTimedWait(addr self.eventList, addr self.hMutex, tsSec, tsNsec)
      threadMutexUnlock(addr self.hMutex)
      self.isSignaledMutex.lock()
      if self.isSignaled:
        self.isSignaled = false
        self.isSignaledMutex.unlock()
        return
      timeoutMs = timeoutMs -% 30
      self.isSignaledMutex.unlock()
    tsNsec = timeoutMs *% 1000000 +% tsNsec
    if 999999999 < tsNsec:
      tsNsec = tsNsec +% -1000000000
      tsSec = tsSec +% 1
    threadMutexLock(addr self.hMutex)
    discard threadCondTimedWait(addr self.eventList, addr self.hMutex, tsSec, tsNsec)
    threadMutexUnlock(addr self.hMutex)
    self.isSignaledMutex.lock()
  self.isSignaled = false
  self.isSignaledMutex.unlock()
