import api

proc appendCoroutineTime(self: var Scheduler, v: float64) =
  self.coroutineTimeSum = self.coroutineTimeSum + v
  self.coroutineTimes.add v
  if self.coroutineTimes.len == 100:
    self.coroutineTimeSum = self.coroutineTimeSum - self.coroutineTimes[0]
    self.coroutineTimes.delete(0)

proc averagePenalty(self: Scheduler): float64 =
  if self.coroutineTimes.len != 0:
    result = self.coroutineTimeSum / float64(uint32(self.coroutineTimes.len)) * 6.0

func frameTimeSum(v: seq[float32]): float32 =
  var i = 0
  let wide = v.len and 0x7ffffff8
  if wide != 0:
    var a, b: array[4, float32]
    while i < wide:
      for k in 0 ..< 4:
        a[k] = a[k] + v[i + k]
        b[k] = b[k] + v[i + 4 + k]
      i += 8
    for k in 0 ..< 4:
      b[k] = b[k] + a[k]
    result = (b[2] + b[0]) + (b[3] + b[1])
  while i < v.len:
    result = result + v[i]
    inc i

proc deletePool(pool: ptr WorkerPool) =
  if pool != nil:
    pool[].destruct()
    reset(pool[])
    dealloc(pool)

proc replacePool(slot: var ptr WorkerPool, scheduler: var Scheduler, name: string, count: uint32, async: bool) =
  let pool = create(WorkerPool)
  pool[].construct(scheduler, name, count, async)
  let old = slot
  slot = pool
  deletePool(old)

proc takePool(slot: var ptr WorkerPool) =
  let old = slot
  slot = nil
  deletePool(old)

proc deleteScheduler(scheduler: ptr Scheduler) =
  if scheduler != nil:
    scheduler[].destruct()
    reset(scheduler[])
    dealloc(scheduler)

proc construct(self: var Scheduler) {.impl: "scheduler_construct".} =
  self = Scheduler()
  self.effectiveTargetFPS = 60
  self.targetFPS = 60
  self.nextStarveCheck = systemClockNowNs() +% 3000000000'i64
  self.normalFrames = 0
  self.starvedFrames = 0

proc setTargetFPS(self: var Scheduler, fps: uint32) {.impl: "scheduler_setTargetFPS".} =
  self.effectiveTargetFPS = fps
  self.targetFPS = fps
  self.nextStarveCheck = systemClockNowNs() +% 3000000000'i64
  self.normalFrames = 0
  self.starvedFrames = 0

proc destruct(self: var Scheduler) {.impl: "scheduler_destruct".} =
  let pools = self.pools
  for pool in pools:
    pool[].setScheduler(nil)
  self.pools = @[]
  self.coroutineTimes = @[]
  self.frameTimes = @[]

proc registerPool(self: var Scheduler, pool: var WorkerPool) {.impl: "scheduler_registerPool".} =
  self.pools.add addr pool

proc unregisterPool(self: var Scheduler, pool: var WorkerPool) {.impl: "scheduler_unregisterPool".} =
  let i = self.pools.find(addr pool)
  if i >= 0:
    self.pools[i] = self.pools[^1]
    self.pools.setLen(self.pools.len - 1)
  if uint32(self.pools.len) <= self.nextCoroutinePool:
    self.nextCoroutinePool = 0

proc start(self: var Scheduler, workerCount: uint32) {.impl: "scheduler_start".} =
  let count = if 2'u32 < workerCount: workerCount else: 2'u32
  replacePool(WorkerPool.MAIN_THREAD, self, "Main Thread", 1, false)
  let streamingThreads = when defined(windows): min(6'u32, (count + 1) div 2)
                         else: count - 1
  replacePool(WorkerPool.ASYNC, self, "Streaming Pool", streamingThreads, true)
  replacePool(WorkerPool.DISK, self, "IO Thread", 1, true)
  replacePool(WorkerPool.NETWORK, self, "REST Thread", 1, true)
  let group = newTaskGroup(WorkerPool.DISK[], "IO Group")
  let old = TaskGroup.DISK
  TaskGroup.DISK = group
  if old != nil:
    old.destruct()

proc destroySingleton(T: typedesc[Scheduler]) {.impl: "scheduler_destroySingleton".} =
  let group = TaskGroup.DISK
  TaskGroup.DISK = nil
  if group != nil:
    group.destruct()
  takePool(WorkerPool.MAIN_THREAD)
  takePool(WorkerPool.ASYNC)
  takePool(WorkerPool.DISK)
  takePool(WorkerPool.NETWORK)
  let instance = Scheduler.mInstance
  Scheduler.mInstance = nil
  deleteScheduler(instance)

proc runCoroutines(self: var Scheduler, timeCap: float64): bool {.impl: "scheduler_runCoroutines".} =
  if 0.0 >= timeCap:
    return false
  let start = getTimeS()
  var index = self.nextCoroutinePool
  var visited = 0'u32
  var misses = 0'i32
  var last = start
  while true:
    let worked = self.pools[int(index)][].processNext()
    if not worked:
      inc misses
      if int32(self.pools.len) <= misses:
        return true
    let now = getTimeS()
    if timeCap <= now - start:
      break
    if worked:
      self.appendCoroutineTime(now - last)
      last = now
    inc visited
    let count = uint32(self.pools.len)
    if visited == count:
      visited = 0
      misses = 0
    index = (self.nextCoroutinePool + 1) mod count
    self.nextCoroutinePool = index
  false

proc getTimeCap(self: var Scheduler, fps: uint32): float64 {.impl: "scheduler_getTimeCap".} =
  let penalty = self.averagePenalty()
  1.0 / float64(fps) - penalty

proc processCoroutines(self: var Scheduler, elapsed: float64) {.impl: "scheduler_processCoroutines".} =
  var timeCap = 0.10000000149011612
  if self.effectiveTargetFPS != 0:
    timeCap = 1.0 / float64(self.effectiveTargetFPS) - elapsed - self.averagePenalty()
  if not self.runCoroutines(timeCap):
    self.starvedFrames = self.starvedFrames +% 1
    self.appendCoroutineTime(0.0)
  else:
    self.normalFrames = self.normalFrames +% 1
  let now = systemClockNowNs()
  self.frameTimes.add float32(now -% self.lastFrameTime) * 9.999999717180685e-10'f32
  self.lastFrameTime = now
  if now < self.nextStarveCheck:
    return
  let sum = frameTimeSum(self.frameTimes)
  let samples = uint32(self.frameTimes.len)
  let fps = self.effectiveTargetFPS
  self.frameTimes.setLen(0)
  var lower = cast[uint32](self.normalFrames) div 3 < cast[uint32](self.starvedFrames)
  var load = 0'f32
  if not lower:
    let budget = 1'f32 / float32(float64(fps))
    load = -0.05'f32 * budget + sum / float32(float64(samples))
    lower = load > budget
  if lower:
    self.effectiveTargetFPS = if fps >= 20'u32: fps shr 1 else: 0'u32
  else:
    var raised = if fps != 0: fps + fps else: 10'u32
    if raised >= self.targetFPS:
      raised = self.targetFPS
    if not (load > 1'f32 / float32(float64(raised))):
      self.effectiveTargetFPS = raised
  self.normalFrames = 0
  self.starvedFrames = 0
  self.nextStarveCheck = now +% 3000000000'i64

proc getNumberOfStarvedFrames(self: Scheduler): int32 {.impl: "scheduler_getNumberOfStarvedFrames".} =
  self.starvedFrames

proc isStarved(T: typedesc[Scheduler]): bool {.impl: "scheduler_isStarved".} =
  let s = Scheduler.singleton()
  s.effectiveTargetFPS != s.targetFPS

proc singleton(T: typedesc[Scheduler]): ptr Scheduler {.impl: "scheduler_singleton".} =
  if Scheduler.mInstance == nil:
    let instance = create(Scheduler)
    instance[].construct()
    let old = Scheduler.mInstance
    Scheduler.mInstance = instance
    deleteScheduler(old)
  Scheduler.mInstance

proc getEffectiveTargetFPS(self: Scheduler): uint32 {.impl: "scheduler_getEffectiveTargetFPS".} =
  self.effectiveTargetFPS
