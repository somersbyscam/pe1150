import api
import gamemath

proc destruct(self: TouchTurnInteractControl) {.impl: "TouchTurnInteractControl_destruct".} =
  TouchControl_destruct(self)

proc construct(self: TouchTurnInteractControl, areaCallback: proc (): RectangleArea {.closure, raises: [].}, buttonId0: int16, buttonId1: int16, buttonId2: int16, a4: float32, a5: float32) {.impl: "touchturninteractcontrol_construct".} =
  construct(TouchControl(self), areaCallback)
  self.buttonId0 = buttonId0
  self.buttonId1 = buttonId1
  self.buttonId2 = buttonId2
  self.unk28 = a4
  self.unk2c = a5
  self.state = TouchTurnInteractControlState(0)
  self.activePointerId = -1
  self.stateTime = 0
  self.moveDelta = 0
  self.unk44 = false
  self.unk48 = 0
  self.unk4c = 0

proc moveDeadzone(d: float32): float32 =
  let s = if 0'f32 <= d: 0'f32 else: -0.0'f32
  if abs(s) < abs(d): d - s else: 0'f32

proc isActive(self: TouchTurnInteractControl): bool {.impl: "touchturninteractcontrol_isActive".} =
  self.activePointerId != -1

proc tick(self: TouchTurnInteractControl, queue: var InputEventQueue, points: var TouchPointResults, a2: int32) {.impl: "touchturninteractcontrol_tick".} =
  var x, y: float32
  case int32(self.state)
  of 0:
    self.activePointerId = self.getNewActivePointer(points, self.unk48, self.unk4c)
    if self.activePointerId != -1:
      self.switchState(queue, TouchTurnInteractControlState(1))
  of 1:
    if self.updateActivePointer(points, x, y):
      self.incrementMoveDelta(queue, x, y, a2)
      let moved = (self.moveDelta / float32(self.windowWidth)) * self.unk2c
      let now = getTimeS()
      if moved >= 0.05'f32:
        self.state = TouchTurnInteractControlState(2)
      elif float32(now - self.stateTime) >= 0.4'f32:
        self.switchState(queue, TouchTurnInteractControlState(3))
      for p in points.points.mitems:
        if p.id == self.activePointerId:
          p.unk10 = true
    else:
      let scale = self.unk2c
      let delta = self.moveDelta
      let width = float32(self.windowWidth)
      let elapsed = float32(getTimeS() - self.stateTime)
      if elapsed >= 0.25'f32 or (delta / width) * scale > 0.05'f32 or not (elapsed >= 0'f32):
        self.switchState(queue, TouchTurnInteractControlState(0))
      else:
        self.switchState(queue, TouchTurnInteractControlState(4))
  of 2:
    if self.updateActivePointer(points, x, y):
      self.incrementMoveDelta(queue, x, y, a2)
    else:
      self.switchState(queue, TouchTurnInteractControlState(0))
  of 3:
    if self.updateActivePointer(points, x, y):
      self.incrementMoveDelta(queue, x, y, a2)
      if (self.moveDelta / float32(self.windowWidth)) * self.unk2c >= 0.05'f32:
        self.switchState(queue, TouchTurnInteractControlState(2))
    else:
      self.switchState(queue, TouchTurnInteractControlState(0))
  of 4:
    self.switchState(queue, TouchTurnInteractControlState(0))
  else:
    discard

proc updateActivePointer(self: TouchTurnInteractControl, points: var TouchPointResults, x: var float32, y: var float32): bool {.impl: "touchturninteractcontrol_updateActivePointer".} =
  if self.areaCallback == nil:
    return false
  let area = self.areaCallback()
  for p in points.points:
    if p.id == self.activePointerId and area.isInside(p.x, p.y) and p.unk14 == 2:
      x = p.x
      y = p.y
      return true
  self.activePointerId = -1
  false

proc switchState(self: TouchTurnInteractControl, queue: var InputEventQueue, state: TouchTurnInteractControlState) {.impl: "touchturninteractcontrol_switchState".} =
  let now = getTimeS()
  case int32(state)
  of 0:
    self.moveDelta = 0
    self.activePointerId = -1
    queue.enqueueButton(self.buttonId0, ButtonState(0), false, FocusImpact(2), -1)
    if self.unk44:
      queue.enqueueButton(self.buttonId2, ButtonState(0), false, FocusImpact(2), -1)
      self.unk44 = false
  of 1:
    queue.enqueueButton(self.buttonId0, ButtonState(1), false, FocusImpact(2), -1)
    self.stateTime = now
    self.moveDelta = 0
  of 3:
    queue.enqueueButton(self.buttonId2, ButtonState(1), false, FocusImpact(2), -1)
    self.unk44 = true
  of 4:
    queue.enqueueButtonPressAndRelease(self.buttonId1, FocusImpact(2))
  else:
    discard
  self.state = state

proc incrementMoveDelta(self: TouchTurnInteractControl, queue: var InputEventQueue, dx: float32, dy: float32, a3: int32) {.impl: "touchturninteractcontrol_incrementMoveDelta".} =
  let ddx = moveDeadzone(dx - self.unk48) * self.unk28
  let ddy = float32(a3) * moveDeadzone(dy - self.unk4c) * self.unk28
  let len = sqrt(ddy * ddy + ddx * ddx)
  self.moveDelta = (if 200'f32 < len: 0'f32 else: len) + self.moveDelta
  if zfNe(ddx, 0'f32) or zfNe(ddy, 0'f32):
    queue.enqueueDirection(DirectionId(1), ddx / float32(self.windowWidth), -ddy / float32(self.windowHeight), FocusImpact(2), -1)
  self.unk48 = dx
  self.unk4c = dy

proc getNewActivePointer(self: TouchTurnInteractControl, points: var TouchPointResults, x: var float32, y: var float32): int32 {.impl: "touchturninteractcontrol_getNewActivePointer".} =
  if self.areaCallback == nil:
    return -1
  let area = self.areaCallback()
  for p in points.points.mitems:
    if p.unk14 == 2 and area.isInside(p.x, p.y):
      p.unk14 = 0
      x = p.x
      y = p.y
      return p.id
  -1
