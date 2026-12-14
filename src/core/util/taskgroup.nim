import api

proc construct(self: TaskGroup, pool: var WorkerPool, name: string) {.impl: "taskgroup_construct".} =
  self.pool = addr pool
  self.state = nil
  self.name = name
  new(self.state)
  self.state[] = tgsRunning

proc destruct(self: TaskGroup) {.impl: "taskgroup_destruct".} =
  self.flush()

proc flush(self: TaskGroup) {.impl: "taskgroup_flush".} =
  if self.isEmpty():
    return
  let saved = self.state[]
  var locks = self.pool[].suspendPool()
  self.state[] = tgsFlushing
  for worker in self.pool.workers:
    worker.onTaskGroupFlushed()

  var fresh: ref TaskGroupState
  new(fresh)
  fresh[] = saved
  self.state = fresh

  for held in locks.mitems:
    if held.spinLock.owns and held.spinLock.flag != nil:
      threadSpinUnlock(held.spinLock.flag)
      held.spinLock.owns = false
    if held.mutexLock.owns and held.mutexLock.mutex != nil:
      threadMutexUnlock(held.mutexLock.mutex)
      held.mutexLock.owns = false

proc queue(self: TaskGroup, task: proc (): bool {.closure, raises: [].}, callback: proc () {.closure, raises: [].}, priority: int32, backDownCount: int32) {.impl: "taskgroup_queue".} =
  var t: BackgroundTask
  t.construct(self.state, task, callback, priority, backDownCount)
  self.pool[].queue(t)

proc sync_DEPRECATED_ASK_TOMMO(self: TaskGroup) {.impl: "taskgroup_syncDEPRECATEDASKTOMMO".} =
  if self.state[] == tgsRunning and self.isEmpty():
    return
  self.state[] = tgsSync
  for worker in self.pool.workers:
    worker.resortPriorityQueue()
  while not self.isEmpty():
    discard self.pool[].processNext()
    threadYield()
  self.state[] = tgsRunning

proc pause(self: TaskGroup) {.impl: "taskgroup_pause".} =
  self.state[] = tgsPaused

proc resume(self: TaskGroup) {.impl: "taskgroup_resume".} =
  self.state[] = tgsRunning
  for worker in self.pool.workers:
    worker.onTaskGroupResumed()

proc isEmpty(self: TaskGroup): bool {.impl: "taskgroup_isEmpty".} =
  self.state != nil and isUniqueRef(self.state)

proc getOwnerThreadID(self: TaskGroup): uint32 {.impl: "taskgroup_getOwnerThreadID".} =
  self.pool.workers[0].ownerThread

proc isOwner(self: TaskGroup): bool {.impl: "taskgroup_isOwner".} =
  threadSelf() == self.pool.workers[0].ownerThread
