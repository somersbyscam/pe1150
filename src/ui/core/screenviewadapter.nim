import api

proc init(self: ScreenViewAdapter, width: int32, height: int32) {.impl: "screenviewadapter_init".} =
  self.setSize(Vec2(x: float32(width), y: float32(height)))

proc setSize(self: ScreenViewAdapter, width: int32, height: int32) {.impl: "screenviewadapter_setSize".} =
  self.setSize(Vec2(x: float32(width), y: float32(height)))
  self.resize()

proc updateEvents(self: ScreenViewAdapter) {.impl: "screenviewadapter_updateEvents".} =
  discard

proc handleButtonPress(self: ScreenViewAdapter, button: int16, focusImpact: FocusImpact) {.impl: "screenviewadapter_handleButtonPress".} =
  self.handleButtonEvent(button, ButtonState(1), focusImpact)

proc handleButtonRelease(self: ScreenViewAdapter, button: int16, focusImpact: FocusImpact) {.impl: "screenviewadapter_handleButtonRelease".} =
  self.handleButtonEvent(button, ButtonState(0), focusImpact)

proc handlePointerLocation(self: ScreenViewAdapter, data: PointerLocationEventData, focusImpact: FocusImpact): bool {.impl: "screenviewadapter_handlePointerLocation".} =
  let x = float32(data.x) * GuiData.getInvGuiScale()
  let y = float32(data.y) * GuiData.getInvGuiScale()
  self.handlePointerLocation(Vec2(x: x, y: y), data.flag, focusImpact)

proc getScreenPosFromClient(self: ScreenViewAdapter, pos: Vec2): Vec2 {.impl: "screenviewadapter_getScreenPosFromClient".} =
  let scale = GuiData.getGuiScale()
  Vec2(x: pos.x * scale, y: scale * pos.y)

proc handleLicenseChanged(self: ScreenViewAdapter) {.impl: "screenviewadapter_handleLicenseChanged".} =
  discard

proc handlePointerPressed(self: ScreenViewAdapter, pressed: bool) {.impl: "screenviewadapter_handlePointerPressed".} =
  discard

proc handleBackEvent(self: ScreenViewAdapter, a0: bool): bool {.impl: "screenviewadapter_handleBackEvent".} =
  false

proc destruct(self: ScreenViewAdapter) {.impl: "screenviewadapter_destruct".} =
  BaseScreen_destruct(self)
