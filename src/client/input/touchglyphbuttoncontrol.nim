import api

proc construct(self: TouchGlyphButtonControl, areaCallback: proc (): RectangleArea {.closure, raises: [].}, visibleCallback: proc (): bool {.closure, raises: [].}, buttonId: int16, colors: ButtonColors, a4: int32, a5: int32, a6: int32, a7: int32, a8: bool, a9: int32, a10: float32, a11: string, a12: bool) {.impl: "touchglyphbuttoncontrol_construct".} =
  self.areaCallback = areaCallback
  self.windowWidth = 0
  self.windowHeight = 0
  self.unk1c = ""
  self.visibleCallback = visibleCallback
  self.buttonId = buttonId
  self.pressed = false
  self.colors = colors
  self.unk54 = a4
  self.unk58 = a5
  self.unk5c = a6
  self.unk60 = a7
  self.unk64 = a8
  self.unk65 = a12
  self.unk68 = a9
  self.unk6c = 0
  self.unk70 = false
  self.unk74 = a11
  self.unk78 = a10

proc destruct(self: TouchGlyphButtonControl) {.impl: "touchglyphbuttoncontrol_destruct".} =
  self.visibleCallback = nil
  self.areaCallback = nil

proc render(self: TouchGlyphButtonControl, context: InputRenderContext) {.impl: "touchglyphbuttoncontrol_render".} =
  if self.visibleCallback == nil or not self.visibleCallback() or self.unk5c == 0:
    return
  let area = self.areaCallback()
  if area.isEmpty():
    return
  let first = if self.pressed: 0 else: 4
  context.setColor(Color(r: self.colors.unk0[first], g: self.colors.unk0[first + 1], b: self.colors.unk0[first + 2], a: self.colors.unk0[first + 3]))
  context.drawRect(area.scale(self.unk78), self.unk54, self.unk58, self.unk5c, self.unk60)

proc tick(self: TouchGlyphButtonControl, queue: var InputEventQueue, points: var TouchPointResults, a2: int32) {.impl: "touchglyphbuttoncontrol_tick".} =
  if self.visibleCallback == nil or not self.visibleCallback():
    return
  let previous = self.pressed
  self.pressed = false
  if self.areaCallback == nil:
    return
  let area = self.areaCallback()
  if self.unk70:
    let frames = self.unk6c
    self.unk6c = frames + 1
    if 0x13 < frames:
      self.unk70 = false
  for p in points.points.mitems:
    if p.unk10:
      continue
    let mode = self.unk68
    if mode == 4:
      if area.isInside(p.x, p.y):
        if int32(p.state) == 0:
          if not self.unk70:
            self.unk70 = true
            self.unk6c = 0
          elif p.unk14 == 2 or (previous and self.unk65):
            self.pressed = true
            self.unk70 = false
        if not self.unk64:
          p.unk14 = 0
    else:
      let state = int32(p.state)
      if area.isInside(p.x, p.y):
        let bit = if state != 0: 1'i32 else: 2'i32
        if (bit and mode) != 0 and (p.unk14 == 2 or (previous and self.unk65)):
          self.pressed = true
        if not self.unk64:
          p.unk14 = if self.unk68 != 2: 0 else: 1
  if self.pressed != previous:
    queue.enqueueButton(self.buttonId, ButtonState(int32(self.pressed)), false, FocusImpact(2), -1)

proc release(self: TouchGlyphButtonControl, queue: var InputEventQueue) {.impl: "touchglyphbuttoncontrol_release".} =
  if self.pressed:
    queue.enqueueButton(self.buttonId, ButtonState(0), false, FocusImpact(2), -1)
