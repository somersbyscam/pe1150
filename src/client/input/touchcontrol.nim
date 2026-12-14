import api

proc construct(self: TouchControl, areaCallback: proc (): RectangleArea {.closure, raises: [].}) {.impl: "touchcontrol_construct".} =
  self.areaCallback = areaCallback
  self.windowWidth = 0
  self.windowHeight = 0
  self.unk1c = ""

proc destruct(self: TouchControl) {.impl: "touchcontrol_destruct".} =
  self.areaCallback = nil

proc render(self: TouchControl, context: InputRenderContext) {.impl: "touchcontrol_render".} =
  discard

proc tick(self: TouchControl, queue: var InputEventQueue, points: var TouchPointResults, a2: int32) {.impl: "touchcontrol_tick".} =
  discard

proc release(self: TouchControl, queue: var InputEventQueue) {.impl: "touchcontrol_release".} =
  discard

proc setWindowSize(self: TouchControl, width: int32, height: int32) {.impl: "touchcontrol_setWindowSize".} =
  self.windowWidth = width
  self.windowHeight = height
