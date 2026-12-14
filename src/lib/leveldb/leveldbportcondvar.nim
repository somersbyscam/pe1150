import api
import statushelpers

proc construct(self: var LeveldbPortCondVar, mu: ptr LeveldbPortMutex) {.impl: "leveldbportcondvar_construct".} =
  self.mu = mu
  threadCondInit(addr self.cv)

proc destruct(self: var LeveldbPortCondVar) {.impl: "leveldbportcondvar_destruct".} =
  threadCondDestroy(addr self.cv)

proc wait(self: var LeveldbPortCondVar) {.impl: "leveldbportcondvar_wait".} =
  pthreadCall("wait", threadCondWait(addr self.cv, addr self.mu.mu))

proc signal(self: var LeveldbPortCondVar) {.impl: "leveldbportcondvar_signal".} =
  threadCondSignal(addr self.cv)

proc signalAll(self: var LeveldbPortCondVar) {.impl: "leveldbportcondvar_signalAll".} =
  threadCondBroadcast(addr self.cv)
