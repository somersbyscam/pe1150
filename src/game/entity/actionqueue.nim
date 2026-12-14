import api

proc construct(self: var ActionQueue) {.impl: "actionqueue_construct".} =
  self.events = @[]

proc pushBackActionEvent(self: var ActionQueue, event: ActionEvent) {.impl: "actionqueue_pushBackActionEvent".} =
  self.events.add event

proc getNextActionEvent(self: var ActionQueue, event: var ActionEvent): bool {.impl: "actionqueue_getNextActionEvent".} =
  if self.events.len == 0:
    return false
  event = self.events[0]
  self.events.delete(0)
  true

proc clearQueue(self: var ActionQueue) {.impl: "actionqueue_clearQueue".} =
  self.events.setLen(0)
