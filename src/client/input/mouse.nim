import api

proc reset(T: typedesc[Mouse]) {.impl: "mouse_reset".} =
  Mouse.instance.reset()

proc getButtonState(T: typedesc[Mouse], button: int32): int32 {.impl: "mouse_getButtonState".} =
  Mouse.instance.getButtonState(button)

proc isButtonDown(T: typedesc[Mouse], button: int32): bool {.impl: "mouse_isButtonDown".} =
  Mouse.instance.isButtonDown(button)

proc getX(T: typedesc[Mouse]): int32 {.impl: "mouse_getX".} =
  int32(Mouse.instance.x)

proc getY(T: typedesc[Mouse]): int32 {.impl: "mouse_getY".} =
  int32(Mouse.instance.y)

proc getDX(T: typedesc[Mouse]): int32 {.impl: "mouse_getDX".} =
  Mouse.instance.getDX()

proc getDY(T: typedesc[Mouse]): int32 {.impl: "mouse_getDY".} =
  Mouse.instance.getDY()

proc reset2(T: typedesc[Mouse]) {.impl: "mouse_reset2".} =
  Mouse.instance.reset2()

proc next(T: typedesc[Mouse]): bool {.impl: "mouse_next".} =
  Mouse.instance.next()

proc rewind(T: typedesc[Mouse]) {.impl: "mouse_rewind".} =
  Mouse.instance.index = -1

proc getEventButtonState(T: typedesc[Mouse]): bool {.impl: "mouse_getEventButtonState".} =
  Mouse.instance.getEventButtonState()

proc getEventButton(T: typedesc[Mouse]): int32 {.impl: "mouse_getEventButton".} =
  Mouse.instance.getEventButton()

proc getEvent(T: typedesc[Mouse]): ptr MouseAction {.impl: "mouse_getEvent".} =
  Mouse.instance.getEvent()

proc feed(T: typedesc[Mouse], action: char, data: char, x: int16, y: int16) {.impl: "mouse_feed".} =
  Mouse.instance.feed(action, data, x, y, 0, 0, false)

proc feed(T: typedesc[Mouse], action: char, data: char, x: int16, y: int16, dx: int16, dy: int16) {.impl: "mouse_feedV2".} =
  Mouse.instance.feed(action, data, x, y, dx, dy, false)

proc feedRelative(T: typedesc[Mouse], action: char, data: char, dx: int16, dy: int16) {.impl: "mouse_feedRelative".} =
  Mouse.instance.feed(action, data, Mouse.instance.x, Mouse.instance.y, dx, dy, false)
