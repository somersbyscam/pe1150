import api

proc destruct(self: TouchGuiPassthroughControl) {.impl: "TouchGuiPassthroughControl_destruct".} =
  TouchControl_destruct(self)

proc construct(self: TouchGuiPassthroughControl, areaCallback: proc (): RectangleArea {.closure, raises: [].}, buttonId: int16) {.impl: "touchguipassthroughcontrol_construct".} =
  construct(TouchControl(self), areaCallback)
  self.unk20 = 2
  self.buttonId = buttonId

proc tick(self: TouchGuiPassthroughControl, queue: var InputEventQueue, points: var TouchPointResults, a2: int32) {.impl: "touchguipassthroughcontrol_tick".} =
  let previous = self.unk20
  self.unk20 = 0
  if self.areaCallback == nil:
    return
  let area = self.areaCallback()
  var x = 0'i32
  var y = 0'i32
  for p in points.points:
    if area.isInside(p.x, p.y) and p.unk14 == 2:
      self.unk20 = 1
      x = ftoi(p.x)
      y = ftoi(p.y)
  if self.unk20 == 1:
    queue.enqueuePointerLocation(InputMode.touch, cast[int16](x), cast[int16](y), FocusImpact(2), false)
  if previous != 2 and self.unk20 != previous:
    queue.enqueueButton(self.buttonId, ButtonState(int32(cast[int8](self.unk20))), false, FocusImpact(2), -1)
