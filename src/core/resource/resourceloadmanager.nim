import api

proc construct(self: ResourceLoadManagerResourceLoadTask, manager: var ResourceLoadManager, loadType: ResourceLoadType, dependentResource: ResourceLoadType, loadCallback: proc () {.closure, raises: [].}, completeCallback: proc () {.closure, raises: [].}) {.impl: "resourceloadmanager_construct".} =
  self.manager = addr manager
  self.loadType = loadType
  self.loadCallback = loadCallback
  self.completeCallback = completeCallback
  self.finished = false
  self.running = false
  self.dependentResource = dependentResource

proc finished(self: ResourceLoadManagerResourceLoadTask): bool {.impl: "resourceloadmanager_finished".} =
  self.finished

proc running(self: ResourceLoadManagerResourceLoadTask): bool {.impl: "resourceloadmanager_running".} =
  self.running

proc start(self: ResourceLoadManagerResourceLoadTask) {.impl: "resourceloadmanager_start".} =
  let self {.cursor.} = self
  self.running = true
  let group = self.manager[].getTaskGroupFor(self.loadType)
  let task = proc (): bool {.closure, raises: [].} =
    if self.loadCallback != nil:
      self.loadCallback()
    true
  let complete = proc () {.closure, raises: [].} =
    if self.completeCallback != nil:
      self.completeCallback()
    self.finished = true
    discard self.manager[].update()
  group.queue(task, complete, 1, -1)

proc getTaskGroupFor(self: var ResourceLoadManager, loadType: ResourceLoadType): TaskGroup {.impl: "resourceloadmanager_getTaskGroupFor".} =
  var at = 0
  while at < self.taskGroups.len:
    let key = cast[uint32](int32(self.taskGroups[at].loadType))
    if key == cast[uint32](int32(loadType)):
      return self.taskGroups[at].group
    if key > cast[uint32](int32(loadType)):
      break
    inc at
  self.taskGroups.insert((loadType: loadType, group: newTaskGroup(WorkerPool.ASYNC[], "Resource loading group")), at)
  self.taskGroups[at].group

proc getResourceLoadType(self: ResourceLoadManagerResourceLoadTask): ResourceLoadType {.impl: "resourceloadmanager_getResourceLoadType".} =
  self.loadType

proc getDependentResource(self: ResourceLoadManagerResourceLoadTask): ResourceLoadType {.impl: "resourceloadmanager_getDependentResource".} =
  self.dependentResource

proc destruct(self: var ResourceLoadManager) {.impl: "resourceloadmanager_destruct".} =
  for entry in self.taskGroups:
    entry.group.flush()
  self.tasks.setLen(0)
  self.sync(ResourceLoadType(-1))
  self.taskGroups.setLen(0)

proc cancel(self: var ResourceLoadManager) {.impl: "resourceloadmanager_cancel".} =
  for entry in self.taskGroups:
    entry.group.flush()
  self.tasks.setLen(0)

proc sync(self: var ResourceLoadManager, loadType: ResourceLoadType) {.impl: "resourceloadmanager_sync".} =
  while true:
    for entry in self.taskGroups:
      if (int32(entry.loadType) and int32(loadType)) != 0:
        entry.group.sync_DEPRECATED_ASK_TOMMO()
    if self.allComplete(loadType):
      return

proc loadResource(self: var ResourceLoadManager, loadType: ResourceLoadType, dependentResource: ResourceLoadType, loadCallback: proc () {.closure, raises: [].}, completeCallback: proc () {.closure, raises: [].}) {.impl: "resourceloadmanager_loadResource".} =
  let task = ResourceLoadManagerResourceLoadTask()
  construct(task, self, loadType, dependentResource, loadCallback, completeCallback)
  self.tasks.add task
  if int32(dependentResource) == 0:
    self.tasks[^1].start()

proc loadResource(self: var ResourceLoadManager, loadType: ResourceLoadType, dependentResources: seq[ResourceLoadType], loadCallback: proc () {.closure, raises: [].}, completeCallback: proc () {.closure, raises: [].}) {.impl: "resourceloadmanager_loadResourceV2".} =
  var mask = 0'i32
  for resource in dependentResources:
    mask = mask or int32(resource)
  self.loadResource(loadType, ResourceLoadType(mask), loadCallback, completeCallback)

proc update(self: var ResourceLoadManager): uint32 {.impl: "resourceloadmanager_update".} =
  var mask = 0'u32
  var i = 0
  while i < self.tasks.len:
    if self.tasks[i].running and not self.tasks[i].finished:
      mask = mask or cast[uint32](int32(self.tasks[i].loadType))
      inc i
      continue
    let task = self.tasks[i]
    if not task.running and (cast[uint32](int32(task.dependentResource)) and mask) == 0:
      task.start()
    if not task.finished:
      mask = mask or cast[uint32](int32(task.loadType))
      inc i
    else:
      self.tasks.delete(i)
  mask

proc allComplete(self: ResourceLoadManager, loadType: ResourceLoadType): bool {.impl: "resourceloadmanager_allComplete".} =
  for task in self.tasks:
    if not task.finished and (int32(task.loadType) and int32(loadType)) != 0:
      return false
  for entry in self.taskGroups:
    if (int32(entry.loadType) and int32(loadType)) != 0 and not entry.group.isEmpty():
      return false
  true
