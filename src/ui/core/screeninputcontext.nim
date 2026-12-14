import api

proc construct(self: var ScreenInputContext) {.impl: "screeninputcontext_construct".} =
  self.eventQueue = @[]
  self.buttonUpRequests = @[]

proc enqueueEvent(self: var ScreenInputContext, event: ScreenEvent) {.impl: "screeninputcontext_enqueueEvent".} = self.eventQueue.add event

proc getEventQueue(self: var ScreenInputContext): var seq[ScreenEvent] {.impl: "screeninputcontext_getEventQueue".} = self.eventQueue

proc requestButtonUpRightOfFirstRefusal(self: var ScreenInputContext, buttonId: int16, control: UIControl) {.impl: "screeninputcontext_requestButtonUpRightOfFirstRefusal".} =
  if control != nil:
    discard control.getName()
    self.buttonUpRequests.add ScreenInputContextButtonUpRequest(buttonId: buttonId, control: weak(control))

proc getButtonUpRightOfFirstRefusalRequests(self: var ScreenInputContext): var seq[ScreenInputContextButtonUpRequest] {.impl: "screeninputcontext_getButtonUpRightOfFirstRefusalRequests".} = self.buttonUpRequests
