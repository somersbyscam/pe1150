import api

proc construct(self: TouchTextButtonControl, positionCallback: proc (): Vec2 {.closure, raises: [].}, visibleCallback: proc (): bool {.closure, raises: [].}, textCallback: proc (): string {.closure, raises: [].}, buttonId: int16, colors: ButtonColors, a5: int32, a6: int32, a7: int32, a8: int32, a9: bool, a10: int32) {.impl: "touchtextbuttoncontrol_construct".} =
  let self {.cursor.} = self
  self.areaCallback = proc (): RectangleArea {.closure, raises: [].} = self.area
  self.windowWidth = 0
  self.windowHeight = 0
  self.unk1c = ""
  self.visibleCallback = visibleCallback
  self.buttonId = buttonId
  self.pressed = false
  self.colors = colors
  self.unk54 = a5
  self.unk58 = a6
  self.unk5c = a7
  self.unk60 = a8
  self.unk64 = a9
  self.unk65 = false
  self.unk68 = a10
  self.unk6c = 0
  self.unk70 = false
  self.unk74 = ""
  self.unk78 = 1.0'f32
  self.positionCallback = positionCallback
  self.textCallback = textCallback
  self.unk9c = 0
  self.unka0 = 0
  self.area = RectangleArea(x0: 0, x1: 0, y0: 0, y1: 0)

proc destruct(self: TouchTextButtonControl) {.impl: "touchtextbuttoncontrol_destruct".} =
  self.positionCallback = nil
  self.textCallback = nil
  TouchGlyphButtonControl_destruct(self)

proc render(self: TouchTextButtonControl, context: InputRenderContext) {.impl: "touchtextbuttoncontrol_render".} =
  let current = if self.textCallback != nil: self.textCallback() else: ""
  if current.len == 0:
    return
  let position = self.positionCallback()
  if self.unk1c != current or fne(self.unk9c, position.x) or fne(self.unka0, position.y):
    self.unk9c = position.x
    self.unka0 = position.y
    self.unk1c = current
    self.area = context.measureText(position, current)
  TouchGlyphButtonControl_render(TouchGlyphButtonControl(self), context)
  if self.visibleCallback == nil or not self.visibleCallback():
    return
  discard self.textCallback()
  context.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 0.8000001'f32))
  context.drawText(self.area, current)
