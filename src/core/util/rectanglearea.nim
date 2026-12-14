import api

proc construct(self: var RectangleArea) {.impl: "rectanglearea_construct".} =
  self = RectangleArea()

proc construct(self: var RectangleArea, x0: float32, y0: float32, x1: float32, y1: float32, unused: bool) {.impl: "rectanglearea_constructV2".} =
  self.x0 = x0
  self.x1 = x1
  self.y0 = y0
  self.y1 = y1

proc assign(self: var RectangleArea, other: RectangleArea) {.impl: "rectanglearea_assign".} =
  self = other

proc set(self: var RectangleArea, x0: float32, y0: float32, x1: float32, y1: float32) {.impl: "rectanglearea_set".} =
  self.x0 = x0
  self.y0 = y0
  self.x1 = x1
  self.y1 = y1

proc isInside(self: RectangleArea, x: float32, y: float32): bool {.impl: "rectanglearea_isInside".} =
  not (self.x0 > x) and not (x > self.x1) and y >= self.y0 and not (y > self.y1)

proc isEmpty(self: RectangleArea): bool {.impl: "rectanglearea_isEmpty".} =
  not ((self.y1 - self.y0) * (self.x1 - self.x0) >= 1.1920929e-07'f32)

proc centerX(self: RectangleArea): float32 {.impl: "rectanglearea_centerX".} =
  (self.x1 - self.x0) * 0.5'f32 + self.x0

proc centerY(self: RectangleArea): float32 {.impl: "rectanglearea_centerY".} =
  (self.y1 - self.y0) * 0.5'f32 + self.y0

proc grow(self: RectangleArea, amount: float32): RectangleArea {.impl: "rectanglearea_grow".} =
  RectangleArea(x0: self.x0 - amount, x1: self.x1 + amount, y0: self.y0 - amount, y1: self.y1 + amount)

proc grow(self: RectangleArea, amount: Vec2): RectangleArea {.impl: "rectanglearea_growV2".} =
  RectangleArea(x0: self.x0 - amount.x, x1: self.x1 + amount.x, y0: self.y0 - amount.y, y1: self.y1 + amount.y)

proc unionRects(self: RectangleArea, other: RectangleArea): RectangleArea {.impl: "rectanglearea_unionRects".} =
  let eps = 1.1920929e-07'f32
  if not ((other.y1 - other.y0) * (other.x1 - other.x0) >= eps):
    return self
  if not ((self.y1 - self.y0) * (self.x1 - self.x0) >= eps):
    return other
  result.x0 = if not (self.x0 >= other.x0): self.x0 else: other.x0
  result.x1 = if self.x1 > other.x1: self.x1 else: other.x1
  result.y0 = if not (self.y0 >= other.y0): self.y0 else: other.y0
  result.y1 = if self.y1 > other.y1: self.y1 else: other.y1

proc translate(self: RectangleArea, dx: float32, dy: float32): RectangleArea {.impl: "rectanglearea_translate".} =
  RectangleArea(x0: dx + self.x0, x1: dx + self.x1, y0: dy + self.y0, y1: dy + self.y1)

proc resizeAroundCenter(self: RectangleArea, width: float32, height: float32): RectangleArea {.impl: "rectanglearea_resizeAroundCenter".} =
  let cx = (self.x1 - self.x0) * 0.5'f32 + self.x0
  let cy = (self.y1 - self.y0) * 0.5'f32 + self.y0
  let hw = width * 0.5'f32
  let hh = 0.5'f32 * height
  RectangleArea(x0: cx - hw, x1: hw + cx, y0: cy - hh, y1: hh + cy)

proc scale(self: RectangleArea, factor: float32): RectangleArea {.impl: "rectanglearea_scale".} =
  let w = self.x1 - self.x0
  let h = self.y1 - self.y0
  let cx = w * 0.5'f32 + self.x0
  let cy = h * 0.5'f32 + self.y0
  let half = 0.5'f32 * factor
  let hw = w * half
  let hh = half * h
  RectangleArea(x0: cx - hw, x1: hw + cx, y0: cy - hh, y1: hh + cy)

proc clampToNorm(self: RectangleArea): RectangleArea {.impl: "rectanglearea_clampToNorm".} =
  func lane(v: float32): float32 =
    if 1'f32 < v: 1'f32 elif 0'f32 > v: 0'f32 else: v
  RectangleArea(x0: lane(self.x0), x1: lane(self.x1), y0: lane(self.y0), y1: lane(self.y1))
