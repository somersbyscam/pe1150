import api, gamemath

type
  GamepadSlot = object
    connected, crete: bool
    deviceId: int32
    buttons: uint32
    leftActive, rightActive: bool
    leftTrigger, rightTrigger: float32
    rawLx, rawLy, rawRx, rawRy: float32

var slots: seq[GamepadSlot]

proc slotFor(deviceId: int32, create: bool): int32 =
  if deviceId == 0: return -1
  for i in 0 ..< slots.len:
    if slots[i].connected and slots[i].deviceId == deviceId:
      return int32(i)
  if not create: return -1
  for i in 0 ..< slots.len:
    if not slots[i].connected:
      slots[i] = GamepadSlot(connected: true, deviceId: deviceId)
      GameControllerManager.sGamePadManager.setGameControllerConnected(int32(i), true)
      return int32(i)
  let index = int32(slots.len)
  slots.add GamepadSlot(connected: true, deviceId: deviceId)
  GameControllerManager.sGamePadManager.setGameControllerConnected(index, true)
  index

proc gamepadConnect*(deviceId: int32, connected: bool, crete = false) =
  if deviceId == 0: return
  if connected:
    let id = slotFor(deviceId, true)
    if id >= 0: slots[id].crete = crete
  else:
    let id = slotFor(deviceId, false)
    if id >= 0:
      slots[id] = GamepadSlot()
      GameControllerManager.sGamePadManager.setGameControllerConnected(id, false)

proc gamepadButton*(deviceId, button: int32, down: bool) =
  if button notin 0 .. 30: return
  let id = slotFor(deviceId, true)
  if id < 0: return
  let bit = 1'u32 shl button
  let was = (slots[id].buttons and bit) != 0
  if was == down: return
  if down: slots[id].buttons = slots[id].buttons or bit
  else: slots[id].buttons = slots[id].buttons and not bit
  GameControllerManager.sGamePadManager.feedButton(id, button, GameControllerButtonState(int32(down)), true)

proc normalizeAxis(value: float32): float32 =
  const deadzone = 0.15'f32
  if abs(value) <= deadzone: return 0'f32
  (if value < 0'f32: value + deadzone else: value - deadzone) / (1'f32 - deadzone)

proc gamepadLeftStick*(deviceId: int32, rawX, rawY: float32) =
  let id = slotFor(deviceId, true)
  if id < 0: return
  let outX = clamp(normalizeAxis(rawX), -1'f32, 1'f32)
  let outY = clamp(-normalizeAxis(rawY), -1'f32, 1'f32)
  if abs(outX) > 0.1'f32 or abs(outY) > 0.1'f32:
    slots[id].leftActive = true
    GameControllerManager.sGamePadManager.feedStick(id, 0, GameControllerStickState(1), outX, outY)
  elif slots[id].leftActive:
    slots[id].leftActive = false
    GameControllerManager.sGamePadManager.feedStick(id, 0, GameControllerStickState(2), 0'f32, 0'f32)

proc gamepadRightStick*(deviceId: int32, rawX, rawY: float32) =
  let id = slotFor(deviceId, true)
  if id < 0: return
  var dx = rawX
  var dy = -rawY
  let length = sqrt(dx * dx + dy * dy)
  var outX, outY: float32
  if length > 0.15'f32:
    let scaled = (length - 0.15'f32) / 0.85'f32
    let factor = min(scaled, 1'f32) / length
    outX = dx * factor
    outY = dy * factor
  if abs(outX) > 0.001'f32 or abs(outY) > 0.001'f32:
    slots[id].rightActive = true
    GameControllerManager.sGamePadManager.feedStick(id, 1, GameControllerStickState(1), outX, outY)
  elif slots[id].rightActive:
    slots[id].rightActive = false
    GameControllerManager.sGamePadManager.feedStick(id, 1, GameControllerStickState(2), 0'f32, 0'f32)

proc gamepadTrigger*(deviceId, trigger: int32, value: float32) =
  if trigger notin 0 .. 1: return
  let id = slotFor(deviceId, true)
  if id < 0: return
  let clamped = clamp(value, 0'f32, 1'f32)
  let prev = if trigger == 0: slots[id].leftTrigger else: slots[id].rightTrigger
  if abs(clamped - prev) <= 0.001'f32 and (clamped != 0'f32 or prev == 0'f32): return
  if trigger == 0: slots[id].leftTrigger = clamped
  else: slots[id].rightTrigger = clamped
  GameControllerManager.sGamePadManager.feedTrigger(id, trigger, clamped)

proc gamepadHat*(deviceId: int32, x, y: float32) =
  gamepadButton(deviceId, 6, x < -0.5'f32)
  gamepadButton(deviceId, 7, x > 0.5'f32)
  gamepadButton(deviceId, 4, y < -0.5'f32)
  gamepadButton(deviceId, 5, y > 0.5'f32)

proc gamepadAxis*(deviceId, axis: int32, value: float32) =
  ## SDL axis ids: 0/1 left, 2/3 right, 4/5 triggers
  let id = slotFor(deviceId, true)
  if id < 0: return
  case axis
  of 0:
    slots[id].rawLx = value
    gamepadLeftStick(deviceId, slots[id].rawLx, slots[id].rawLy)
  of 1:
    slots[id].rawLy = value
    gamepadLeftStick(deviceId, slots[id].rawLx, slots[id].rawLy)
  of 2:
    slots[id].rawRx = value
    gamepadRightStick(deviceId, slots[id].rawRx, slots[id].rawRy)
  of 3:
    slots[id].rawRy = value
    gamepadRightStick(deviceId, slots[id].rawRx, slots[id].rawRy)
  of 4: gamepadTrigger(deviceId, 0, value)
  of 5: gamepadTrigger(deviceId, 1, value)
  else: discard

proc androidButton(code: int32, crete: bool): int32 =
  if crete:
    case code
    of 0x60: 0
    of 0x61: 1
    of 0x62: 2
    of 0x63: 3
    of 0x64: 10
    of 0x65: 11
    of 0x66: 12
    of 0x67: 13
    of 0x68: 8
    of 0x69: 9
    of 0x13 .. 0x16: code - 0xf
    of 0xbc .. 0xcb: code - 0xad
    else: -1
  else:
    case code
    of 0x60: 0
    of 0x61: 1
    of 0x63: 2
    of 0x64: 3
    of 0x66: 10
    of 0x67: 11
    of 0x6a: 8
    of 0x6b: 9
    of 0x6c, 0x52: 13
    of 0x6d, 0x04: 12
    of 0x13 .. 0x16: code - 0xf
    of 0x17: 0
    of 0xbc .. 0xcb: code - 0xad
    else: -1

proc gamepadAndroidKey*(deviceId, code: int32, down: bool) =
  let id = slotFor(deviceId, true)
  if id < 0: return
  let crete = slots[id].crete
  if not crete and (code == 0x68 or code == 0x69):
    gamepadTrigger(deviceId, if code == 0x68: 0 else: 1, if down: 1'f32 else: 0'f32)
    return
  let button = androidButton(code, crete)
  if button >= 0:
    gamepadButton(deviceId, button, down)

proc gamepadAndroidMotion*(deviceId: int32, lx, ly, rx, ry, lt, rt, hx, hy: float32) =
  gamepadHat(deviceId, hx, hy)
  gamepadLeftStick(deviceId, lx, ly)
  gamepadRightStick(deviceId, rx, ry)
  gamepadTrigger(deviceId, 0, lt)
  gamepadTrigger(deviceId, 1, rt)

proc gamepadReleaseAll*() =
  for i in 0 ..< slots.len:
    if not slots[i].connected: continue
    let id = int32(i)
    if slots[i].buttons != 0:
      for button in 0'i32 .. 30'i32:
        if (slots[i].buttons and (1'u32 shl button)) != 0:
          GameControllerManager.sGamePadManager.feedButton(id, button, GameControllerButtonState(0), true)
      slots[i].buttons = 0
    if slots[i].leftActive:
      slots[i].leftActive = false
      GameControllerManager.sGamePadManager.feedStick(id, 0, GameControllerStickState(2), 0'f32, 0'f32)
    if slots[i].rightActive:
      slots[i].rightActive = false
      GameControllerManager.sGamePadManager.feedStick(id, 1, GameControllerStickState(2), 0'f32, 0'f32)
    if slots[i].leftTrigger != 0'f32:
      slots[i].leftTrigger = 0'f32
      GameControllerManager.sGamePadManager.feedTrigger(id, 0, 0'f32)
    if slots[i].rightTrigger != 0'f32:
      slots[i].rightTrigger = 0'f32
      GameControllerManager.sGamePadManager.feedTrigger(id, 1, 0'f32)
    slots[i].rawLx = 0'f32
    slots[i].rawLy = 0'f32
    slots[i].rawRx = 0'f32
    slots[i].rawRy = 0'f32
