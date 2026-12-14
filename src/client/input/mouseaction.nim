import api

proc construct(self: var MouseAction, action: char, data: char, x: int16, y: int16, pointerId: int32) {.impl: "mouseaction_construct".} =
  self.action = action
  self.data = data
  self.x = x
  self.y = y
  self.dx = 0
  self.dy = 0
  self.pointerId = pointerId

proc construct(self: var MouseAction, action: char, data: char, x: int16, y: int16, dx: int16, dy: int16, pointerId: int32, forceMotionless: bool) {.impl: "mouseaction_constructV2".} =
  self.action = action
  self.data = data
  self.x = x
  self.y = y
  self.dx = dx
  self.dy = dy
  self.pointerId = pointerId
  self.forceMotionless = forceMotionless

proc isButton(self: MouseAction): bool {.impl: "mouseaction_isButton".} =
  cast[uint8](ord(self.action) - 1) < 3'u8
