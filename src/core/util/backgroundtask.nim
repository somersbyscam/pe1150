import api

proc construct(self: var BackgroundTask, groupState: ref TaskGroupState, task: proc (): bool {.closure, raises: [].}, callback: proc () {.closure, raises: [].}, priority: int32, backDownCount: int32) {.impl: "backgroundtask_construct".} =
  self.groupState = groupState
  self.task = task
  self.callback = callback
  self.priority = priority
  self.backDownCount = backDownCount

proc construct(self: var BackgroundTask, other: BackgroundTask) {.impl: "backgroundtask_constructV2".} =
  self = other

proc assign(self: var BackgroundTask, other: BackgroundTask) {.impl: "backgroundtask_assign".} =
  self = other

proc construct(self: var BackgroundTask) {.impl: "backgroundtask_constructV3".} =
  self = BackgroundTask(priority: 0x7fffffff, backDownCount: -1)

proc destruct(self: var BackgroundTask) {.impl: "backgroundtask_destruct".} =
  discard

proc toBool(self: BackgroundTask): bool {.impl: "backgroundtask_toBool".} =
  self.task != nil

proc backDownPriority(self: var BackgroundTask) {.impl: "backgroundtask_backDownPriority".} =
  let priority = self.priority
  var sum: int64
  if self.backDownCount < 0:
    sum = int64(if priority > 0: priority else: 1'i32) * 2
  else:
    sum = int64(priority) + int64(self.backDownCount)
  self.priority = if sum < 0x7fffffff'i64: int32(sum) else: 0x7fffffff'i32

proc acquireCallback(self: var BackgroundTask): BackgroundTaskCallback {.impl: "backgroundtask_acquireCallback".} =
  result.groupState = move(self.groupState)
  result.callback = move(self.callback)

proc `<`(self: BackgroundTask, other: BackgroundTask): bool {.impl: "backgroundtask_operator".} =
  result = self.groupState[] == tgsSync
  if (other.groupState[] == tgsSync) == result:
    result = other.priority < self.priority

proc run(self: var BackgroundTask): bool {.impl: "backgroundtask_run".} =
  {.cast(raises: []).}:
    result = self.task()
