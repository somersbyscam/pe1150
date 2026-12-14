import api

proc isPressed(T: typedesc[MenuPointer]): bool {.impl: "menupointer_isPressed".} =
  MenuPointer.mPressed

proc getX(T: typedesc[MenuPointer]): int32 {.impl: "menupointer_getX".} =
  int32(MenuPointer.mX)

proc getY(T: typedesc[MenuPointer]): int32 {.impl: "menupointer_getY".} =
  int32(MenuPointer.mY)

proc setX(T: typedesc[MenuPointer], x: int16) {.impl: "menupointer_setX".} =
  MenuPointer.mX = x

proc setY(T: typedesc[MenuPointer], y: int16) {.impl: "menupointer_setY".} =
  MenuPointer.mY = y

proc setPressed(T: typedesc[MenuPointer], pressed: bool) {.impl: "menupointer_setPressed".} =
  MenuPointer.mPressed = pressed
