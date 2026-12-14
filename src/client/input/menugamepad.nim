import api

proc getX(T: typedesc[MenuGamePad], stick: int32): float32 {.impl: "menugamepad_getX".} =
  if cast[uint32](stick - 1) < 3'u32: MenuGamePad.mStickValuesX[stick - 1] else: 0

proc isValidStick(T: typedesc[MenuGamePad], stick: int32): bool {.impl: "menugamepad_isValidStick".} =
  cast[uint32](stick - 1) < 3'u32

proc getY(T: typedesc[MenuGamePad], stick: int32): float32 {.impl: "menugamepad_getY".} =
  if cast[uint32](stick - 1) < 3'u32: MenuGamePad.mStickValuesY[stick - 1] else: 0

proc setX(T: typedesc[MenuGamePad], stick: int32, value: float32) {.impl: "menugamepad_setX".} =
  if cast[uint32](stick - 1) < 3'u32:
    MenuGamePad.mStickValuesX[stick - 1] = value

proc setY(T: typedesc[MenuGamePad], stick: int32, value: float32) {.impl: "menugamepad_setY".} =
  if cast[uint32](stick - 1) < 3'u32:
    MenuGamePad.mStickValuesY[stick - 1] = value

proc getDirection(T: typedesc[MenuGamePad], stick: int32): int8 {.impl: "menugamepad_getDirection".} =
  if cast[uint32](stick - 1) >= 3'u32:
    return 0
  let x = MenuGamePad.mStickValuesX[stick - 1]
  let y = MenuGamePad.mStickValuesY[stick - 1]
  let ax = abs(x)
  var m = abs(y)
  if not (abs(y) > ax):
    m = ax
  if zfEq(m, ax):

    if not (x >= 0.3'f32):

      return int8(ord(not (x > -0.3'f32)) * 3)
    return 4

  if not (y >= 0.3'f32):

    return int8(ord(not (y > -0.3'f32)) * 2)
  1

proc getXDirection(T: typedesc[MenuGamePad], stick: int32, threshold: float32): int8 {.impl: "menugamepad_getXDirection".} =
  if cast[uint32](stick - 1) >= 3'u32:
    return 0
  let x = MenuGamePad.mStickValuesX[stick - 1]
  if x < threshold:

    return int8(ord(not (x > -threshold)) * 3)
  4

proc getYDirection(T: typedesc[MenuGamePad], stick: int32, threshold: float32): int8 {.impl: "menugamepad_getYDirection".} =
  if cast[uint32](stick - 1) >= 3'u32:
    return 0
  let y = MenuGamePad.mStickValuesY[stick - 1]
  if y < threshold:

    return int8(ord(not (y > -threshold)) * 2)
  1

proc isTouched(T: typedesc[MenuGamePad], stick: int32): bool {.impl: "menugamepad_isTouched".} =
  let x = MenuGamePad.getX(stick)
  let y = MenuGamePad.getY(stick)
  abs(x) > 0.3'f32 or abs(y) > 0.3'f32
