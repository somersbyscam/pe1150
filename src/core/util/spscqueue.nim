import api

proc innerEnqueue(self: var SPSCQueue[BackgroundTask], v: BackgroundTask): bool {.impl: "spscqueue_innerEnqueue".} =
  innerEnqueue[BackgroundTask](self, v)

proc tryDequeue(self: var SPSCQueue[BackgroundTask], dest: var BackgroundTask): bool {.impl: "spscqueue_tryDequeue".} =
  tryDequeue[BackgroundTask](self, dest)

proc innerEnqueue(self: var SPSCQueue[BackgroundTaskCallback], v: BackgroundTaskCallback): bool {.impl: "spscqueue_innerEnqueueV2".} =
  innerEnqueue[BackgroundTaskCallback](self, v)

proc tryDequeue(self: var SPSCQueue[BackgroundTaskCallback], dest: var BackgroundTaskCallback): bool {.impl: "spscqueue_tryDequeueV2".} =
  tryDequeue[BackgroundTaskCallback](self, dest)

proc destruct(self: var SPSCQueue[BackgroundTaskCallback]) {.impl: "spscqueue_destruct".} =
  destruct[BackgroundTaskCallback](self)

proc tryDequeue(self: var SPSCQueue[proc () {.closure, raises: [].}], dest: var proc () {.closure, raises: [].}): bool {.impl: "spscqueue_tryDequeueV3".} =
  tryDequeue[proc () {.closure, raises: [].}](self, dest)

proc destruct(self: var SPSCQueue[proc () {.closure, raises: [].}]) {.impl: "spscqueue_destructV2".} =
  destruct[proc () {.closure, raises: [].}](self)
