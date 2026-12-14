import api

proc taskLess(a, b: BackgroundTask): bool =
  a < b

proc pushTask(queue: var seq[BackgroundTask], task: sink BackgroundTask) =
  queue.add task
  stdPushHeap(queue, taskLess)

proc popTask(queue: var seq[BackgroundTask]): BackgroundTask =
  if queue.len > 1:
    stdPopHeap(queue, taskLess)
  queue.pop()

proc runLastCallback(self: BackgroundWorker): bool =
  var i = self.pendingCallbacks.len
  while i > 0:
    dec i
    if self.pendingCallbacks[i].groupState[] != tgsPaused:
      let callback = self.pendingCallbacks[i].callback
      callback()
      self.pendingCallbacks.delete(i)
      return true
  false

proc resumeDeferred(self: BackgroundWorker) =
  threadSpinLock(addr self.queueLock)
  var kept = 0
  if self.deferred.len != 0:
    kept = stdRemoveIf(self.deferred.toOpenArray(0, self.deferred.high),
      proc (t: BackgroundTask): bool = t.groupState[] == tgsRunning)

  for i in kept ..< self.deferred.len:
    self.localQueue.pushTask(move(self.deferred[i]))
  self.deferred.setLen(kept)
  threadSpinUnlock(addr self.queueLock)

proc runLoop(self: BackgroundWorker) =
  self.assignWorkerToThisThread(self.name)
  while threadAtomicLoad32(addr self.state) != 0:
    discard threadAtomicXchg8(addr self.idle, 1)
    threadMutexLock(addr self.suspendMutex)
    discard threadAtomicXchg8(addr self.idle, 0)
    discard self.processNextTask()
    threadMutexUnlock(addr self.suspendMutex)

proc getWorkerForThread(T: typedesc[BackgroundWorker], threadId: uint32): BackgroundWorker {.impl: "backgroundworker_getWorkerForThread".} =
  threadMutexLock(addr BackgroundWorker.gLocalWorkerMapMutex)
  result = BackgroundWorker.gLocalWorkerMap.getOrDefault(threadId)
  threadMutexUnlock(addr BackgroundWorker.gLocalWorkerMapMutex)

proc construct(self: BackgroundWorker, name: string, async: bool) {.impl: "backgroundworker_construct".} =
  self.async = async
  self.name = name
  self.thread = 0
  self.ownerThread = 0
  self.workerThreadId = 0
  self.currentTask = initBackgroundTask()
  self.state = BackgroundWorkerState(0)
  self.suspendMutex = 0
  discard threadAtomicXchg8(addr self.queueLock, 0)
  self.semaphore = nil
  self.taskQueue = nil
  self.callbackQueue = nil
  self.deferred = @[]
  self.localQueue = @[]
  self.coworkers = @[]
  self.pendingCallbacks = @[]
  new(self.groupState)
  self.groupState[] = tgsRunning

proc destruct(self: BackgroundWorker) {.impl: "backgroundworker_destruct".} =
  self.stop()
  self.groupState = nil
  self.pendingCallbacks = @[]
  self.coworkers = @[]
  self.localQueue = @[]
  self.deferred = @[]
  let callbacks = self.callbackQueue
  if callbacks != nil:
    callbacks[].destruct()
    dealloc(callbacks)
  self.callbackQueue = nil
  let tasks = self.taskQueue
  if tasks != nil:
    destruct[BackgroundTask](tasks[])
    dealloc(tasks)
  self.taskQueue = nil
  self.semaphore = nil
  reset(self.currentTask)
  doAssert self.thread == 0

proc stop(self: BackgroundWorker) {.impl: "backgroundworker_stop".} =
  if threadAtomicLoad32(addr self.state) != 0:
    if self.async:
      self.queueStateChange(BackgroundWorkerState(0))
      if self.thread != 0:
        threadJoin(self.thread)
        self.thread = 0
    self.resetData()

proc queue(self: BackgroundWorker, task: BackgroundTask) {.impl: "backgroundworker_queue".} =
  if threadSelf() != self.workerThreadId:
    discard self.taskQueue[].innerEnqueue(task)
  else:
    threadSpinLock(addr self.queueLock)
    self.localQueue.pushTask(task)
    threadSpinUnlock(addr self.queueLock)
  if self.semaphore != nil:
    self.semaphore[].notify()

proc workerThread(self: BackgroundWorker): bool {.impl: "backgroundworker_workerThread".} =
  threadSelf() == self.workerThreadId

proc assignWorkerToThisThread(self: BackgroundWorker, threadName: string) {.impl: "backgroundworker_assignWorkerToThisThread".} =
  threadSetName(threadName)
  self.workerThreadId = threadSelf()
  threadMutexLock(addr BackgroundWorker.gLocalWorkerMapMutex)
  BackgroundWorker.gLocalWorkerMap[self.workerThreadId] = self
  threadMutexUnlock(addr BackgroundWorker.gLocalWorkerMapMutex)

proc setOwnerThreadToThisThread(self: BackgroundWorker) {.impl: "backgroundworker_setOwnerThreadToThisThread".} =
  let same = self.ownerThread == self.workerThreadId
  self.ownerThread = threadSelf()
  if same:
    self.workerThreadId = self.ownerThread

proc start(self: BackgroundWorker) {.impl: "backgroundworker_start".} =
  let self {.cursor.} = self
  self.setOwnerThreadToThisThread()
  self.resetData()
  discard threadAtomicXchg32(addr self.state, 1)
  if not self.async:
    self.assignWorkerToThisThread(self.name)
  else:
    let thread = threadStart(proc () {.closure, raises: [].} = self.runLoop())
    doAssert self.thread == 0
    self.thread = thread

proc resetData(self: BackgroundWorker) {.impl: "backgroundworker_resetData".} =
  threadSpinLock(addr self.queueLock)
  self.localQueue.setLen(0)
  threadSpinUnlock(addr self.queueLock)
  let callbacks = create(SPSCQueue[BackgroundTaskCallback])
  construct[BackgroundTaskCallback](callbacks[])
  let oldCallbacks = self.callbackQueue
  self.callbackQueue = callbacks
  if oldCallbacks != nil:
    oldCallbacks[].destruct()
    dealloc(oldCallbacks)
  if self.async:
    let tasks = create(SPSCQueue[BackgroundTask])
    construct[BackgroundTask](tasks[])
    let oldTasks = self.taskQueue
    self.taskQueue = tasks
    if oldTasks != nil:
      destruct[BackgroundTask](oldTasks[])
      dealloc(oldTasks)
    var semaphore: ref Semaphore
    new(semaphore)
    semaphore[].construct(false)
    self.semaphore = semaphore
    self.deferred.setLen(0)
  self.currentTask = initBackgroundTask()

proc processNextCallback(self: BackgroundWorker): bool {.impl: "backgroundworker_processNextCallback".} =
  self.fetchAllAvailableCallbacks()
  self.runLastCallback()

proc fetchAllAvailableCallbacks(self: BackgroundWorker) {.impl: "backgroundworker_fetchAllAvailableCallbacks".} =
  var next: BackgroundTaskCallback
  while self.callbackQueue[].tryDequeue(next) and next.callback != nil:
    self.pendingCallbacks.add(move(next))

proc processCallbacks(self: BackgroundWorker): bool {.impl: "backgroundworker_processCallbacks".} =
  self.fetchAllAvailableCallbacks()
  while self.pendingCallbacks.len != 0:
    if not self.runLastCallback():
      break
    self.fetchAllAvailableCallbacks()
    result = true

proc processNext(self: BackgroundWorker): bool {.impl: "backgroundworker_processNext".} =
  self.fetchAllAvailableCallbacks()
  if self.runLastCallback():
    return true
  if not self.async:
    return self.processNextTask()
  false

proc processNextTask(self: BackgroundWorker): bool {.impl: "backgroundworker_processNextTask".} =
  if not self.currentTask.toBool():
    discard self.tryPop()
  if not self.currentTask.toBool():
    return false
  if not self.currentTask.run():
    self.currentTask.backDownPriority()
    threadSpinLock(addr self.queueLock)
    self.localQueue.pushTask(move(self.currentTask))
    threadSpinUnlock(addr self.queueLock)
  elif self.currentTask.callback != nil:
    discard self.callbackQueue[].innerEnqueue(self.currentTask.acquireCallback())
  self.currentTask = initBackgroundTask()
  true

proc tryStealWork(self: BackgroundWorker, dest: var BackgroundTask) {.impl: "backgroundworker_tryStealWork".} =
  for worker in self.coworkers:
    if (threadAtomicLoad8(addr worker.idle) and 1) == 0:

      if threadSpinTryLock(addr worker.queueLock):
        if worker.localQueue.len != 0:
          dest = worker.localQueue.popTask()
        threadSpinUnlock(addr worker.queueLock)
        if dest.toBool():
          return

proc fetchAllAvailableTasks(self: BackgroundWorker) {.impl: "backgroundworker_fetchAllAvailableTasks".} =
  if self.async:
    var next = initBackgroundTask()
    while self.taskQueue[].tryDequeue(next) and next.toBool():
      self.localQueue.pushTask(move(next))

proc tryPop(self: BackgroundWorker): bool {.impl: "backgroundworker_tryPop".} =
  threadSpinLock(addr self.queueLock)
  self.fetchAllAvailableTasks()
  while self.localQueue.len != 0:
    self.currentTask = self.localQueue.popTask()
    let state = self.currentTask.groupState[]
    if state == tgsPaused:
      self.deferred.add(move(self.currentTask))
    elif state == tgsRunning or state == tgsSync:
      threadSpinUnlock(addr self.queueLock)
      return true
    self.currentTask = initBackgroundTask()
  threadSpinUnlock(addr self.queueLock)
  if self.async:
    self.tryStealWork(self.currentTask)
    result = self.currentTask.toBool()
    if not result:

      discard threadAtomicXchg8(addr self.idle, 1)
      threadMutexUnlock(addr self.suspendMutex)
      self.semaphore[].wait()
      threadMutexLock(addr self.suspendMutex)
      result = threadAtomicXchg8(addr self.idle, 0) != 0

proc onTaskGroupResumed(self: BackgroundWorker) {.impl: "backgroundworker_onTaskGroupResumed".} =
  let self {.cursor.} = self
  var t: BackgroundTask
  t.construct(self.groupState, proc (): bool {.closure, raises: [].} =
    self.resumeDeferred()
    true, nil, 0, -1)
  self.queue(t)

proc onTaskGroupFlushed(self: BackgroundWorker) {.impl: "backgroundworker_onTaskGroupFlushed".} =
  self.fetchAllAvailableTasks()
  var kept: seq[BackgroundTask]
  while self.localQueue.len != 0:
    var next = self.localQueue.popTask()
    if next.groupState[] != tgsFlushing:
      kept.pushTask(move(next))
  self.localQueue = move(kept)
  stdRemoveIf(self.deferred, proc (t: BackgroundTask): bool = t.groupState[] == tgsFlushing)
  self.fetchAllAvailableCallbacks()
  stdRemoveIf(self.pendingCallbacks, proc (c: BackgroundTaskCallback): bool = c.groupState[] == tgsFlushing)

proc resortPriorityQueue(self: BackgroundWorker) {.impl: "backgroundworker_resortPriorityQueue".} =
  threadMutexLock(addr self.suspendMutex)
  threadSpinLock(addr self.queueLock)
  if self.localQueue.len != 0:
    stdMakeHeap(self.localQueue, taskLess)
  threadSpinUnlock(addr self.queueLock)
  threadMutexUnlock(addr self.suspendMutex)

proc lockAndSuspendWorkerThread(self: BackgroundWorker): StdPairUniqueLocks {.impl: "backgroundworker_lockAndSuspendWorkerThread".} =
  threadMutexLock(addr self.suspendMutex)
  result.mutexLock = StdUniqueLockMutex(mutex: addr self.suspendMutex, owns: true)
  threadSpinLock(addr self.queueLock)
  result.spinLock = StdUniqueLockSpinLock(flag: addr self.queueLock, owns: true)

proc runPendingTask(self: BackgroundWorker): bool {.impl: "backgroundworker_runPendingTask".} =
  self.currentTask.run()

proc queueStateChange(self: BackgroundWorker, state: BackgroundWorkerState) {.impl: "backgroundworker_queueStateChange".} =
  let self {.cursor.} = self
  threadSpinLock(addr self.queueLock)
  var t: BackgroundTask
  t.construct(self.groupState, proc (): bool {.closure, raises: [].} =
    discard threadAtomicXchg32(addr self.state, uint32(state))
    true, proc () {.closure, raises: [].} = discard, 0, -1)
  self.localQueue.pushTask(move(t))
  threadSpinUnlock(addr self.queueLock)
  if self.semaphore != nil:
    self.semaphore[].notify()

proc getName(self: BackgroundWorker): string {.impl: "backgroundworker_getName".} =
  self.name

proc isIdle(self: BackgroundWorker): bool {.impl: "backgroundworker_isIdle".} =
  (threadAtomicLoad8(addr self.idle) and 1) != 0

proc notifyCoworkers(self: BackgroundWorker, coworkers: seq[BackgroundWorker]) {.impl: "backgroundworker_notifyCoworkers".} =
  self.coworkers.setLen(0)
  for worker in coworkers:
    if worker != self:
      self.coworkers.add unowned(worker)

proc getLocalJobPriorityQueueSize(self: BackgroundWorker): int32 {.impl: "backgroundworker_getLocalJobPriorityQueueSize".} =
  int32(self.localQueue.len)

proc getApproximateJobSize(self: BackgroundWorker): int32 {.impl: "backgroundworker_getApproximateJobSize".} =
  if self.taskQueue != nil:
    result = int32(sizeApprox(self.taskQueue[]))

proc getApproximateCallbackSize(self: BackgroundWorker): int32 {.impl: "backgroundworker_getApproximateCallbackSize".} =
  if self.callbackQueue != nil:
    result = int32(sizeApprox(self.callbackQueue[]))
