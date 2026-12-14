import api

proc construct(self: var WorkerPool, scheduler: var Scheduler, name: string, workerCount: uint32, async: bool) {.impl: "workerpool_construct".} =
  self.scheduler = nil
  self.async = async
  self.workers = @[]
  self.nextWorker = 0
  self.nextProcess = 0
  self.name = name
  var i = 0'u32
  while i != workerCount:
    self.workers.add newBackgroundWorker(self.name & "(" & $i & ")", async)
    inc i
  if self.workers.len != 0:
    let list = self.workers
    for worker in list:
      worker.notifyCoworkers(list)
      worker.start()
  if self.scheduler != nil:
    self.scheduler[].unregisterPool(self)
  self.scheduler = addr scheduler
  scheduler.registerPool(self)

proc setScheduler(self: var WorkerPool, scheduler: ptr Scheduler) {.impl: "workerpool_setScheduler".} =
  if self.scheduler != nil:
    self.scheduler[].unregisterPool(self)
  self.scheduler = scheduler
  if scheduler != nil:
    scheduler[].registerPool(self)

proc destruct(self: var WorkerPool) {.impl: "workerpool_destruct".} =
  for worker in self.workers:
    worker.stop()
  if self.scheduler != nil:
    self.scheduler[].unregisterPool(self)
  self.name = ""
  for i in 0 ..< self.workers.len:
    if self.workers[i] != nil:
      self.workers[i].destruct()
    self.workers[i] = nil
  self.workers = @[]

proc queue(self: var WorkerPool, task: BackgroundTask) {.impl: "workerpool_queue".} =
  self.nextWorker = (self.nextWorker + 1) mod uint32(self.workers.len)
  self.workers[int(self.nextWorker)].queue(task)

proc size(self: WorkerPool): int32 {.impl: "workerpool_size".} =
  int32(self.workers.len)

proc processNext(self: var WorkerPool): bool {.impl: "workerpool_processNext".} =
  var count = uint32(self.workers.len)
  if count != 0:
    var tried = 0'u32
    while true:
      self.nextProcess = (self.nextProcess + 1) mod count
      if self.workers[int(self.nextProcess)].processNext():
        return true
      inc tried
      count = uint32(self.workers.len)
      if not (tried < count):
        break
  false

proc suspendPool(self: var WorkerPool): seq[StdPairUniqueLocks] {.impl: "workerpool_suspendPool".} =
  result = newSeq[StdPairUniqueLocks](self.workers.len)
  for i in 0 ..< self.workers.len:
    threadMutexLock(addr self.workers[i].suspendMutex)
    result[i].mutexLock = StdUniqueLockMutex(mutex: addr self.workers[i].suspendMutex, owns: true)
  for i in 0 ..< self.workers.len:
    threadSpinLock(addr self.workers[i].queueLock)
    result[i].spinLock = StdUniqueLockSpinLock(flag: addr self.workers[i].queueLock, owns: true)
