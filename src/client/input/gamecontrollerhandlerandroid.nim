import api
import gamemath

proc feedAxisButtons(controllerId: int32, previous: float32, current: float32, base: int32) =
  if zfEq(current, 0'f32) or zfNe(previous, 0'f32):
    if zfEq(previous, 0'f32) or zfNe(current, 0'f32):
      if zfNe(previous, 0'f32) and zfNe(current, 0'f32) and zfNe(previous, current):
        let released = 0'f32 < previous
        GameControllerManager.sGamePadManager.feedButton(controllerId, int32(released) or base, GameControllerButtonState(0), true)
        let next = if current <= 0'f32: base else: base + 1
        GameControllerManager.sGamePadManager.feedButton(controllerId, next, GameControllerButtonState(1), true)
    else:
      GameControllerManager.sGamePadManager.feedButton(controllerId, int32(0'f32 < previous) or base, GameControllerButtonState(0), true)
  else:
    GameControllerManager.sGamePadManager.feedButton(controllerId, int32(0'f32 < current) or base, GameControllerButtonState(1), true)

proc construct(self: var GameControllerHandler_Android) {.impl: "gamecontrollerhandlerandroid_construct".} =
  self = default(GameControllerHandler_Android)

proc controllerTouch(self: var GameControllerHandler_Android, deviceId: int32, stick: int32, x: float32, y: float32) {.impl: "gamecontrollerhandlerandroid_controllerTouch".} =
  discard

proc controllerMove(self: var GameControllerHandler_Android, deviceId: int32, stick: int32, x: float32, y: float32) {.impl: "gamecontrollerhandlerandroid_controllerMove".} =
  if GameControllerManager.sGamePadManager.getGameController(deviceId) != nil:
    GameControllerManager.sGamePadManager.feedStick(deviceId, stick, GameControllerStickState(1), x, y)

proc controllerRelease(self: var GameControllerHandler_Android, deviceId: int32, stick: int32, x: float32, y: float32) {.impl: "gamecontrollerhandlerandroid_controllerRelease".} =
  if GameControllerManager.sGamePadManager.getGameController(deviceId) != nil:
    GameControllerManager.sGamePadManager.feedStick(deviceId, stick, GameControllerStickState(2), x, y)

proc processInput(self: var GameControllerHandler_Android, app: pointer, event: pointer, a2: bool): bool {.impl: "gamecontrollerhandlerandroid_processInput".} =
  let eventType = aInputEventGetType(event)
  let deviceId = aInputEventGetDeviceId(event)
  if deviceId notin self.deviceIds:
    discard self.registerDevice(deviceId)
  let controllerId = self.getGameControllerId(deviceId)
  if a2:
    if eventType == 1:
      return false
    discard self.processSwipeInput(controllerId, event)
  else:
    if eventType == 1:
      return self.processKeyInput(controllerId, event)
    if eventType != 2:
      return false
    let motionDevice = aInputEventGetDeviceId(event)

    self.dpadX[controllerId] = aMotionEventGetAxisValue(event, 0xf, 0)
    self.dpadY[controllerId] = aMotionEventGetAxisValue(event, 0x10, 0)
    self.feedDpad(controllerId)
    self.processLeftStickInput(controllerId, event)
    self.processRightStickInput(motionDevice, controllerId, event)
    discard self.processLeftTrigger(motionDevice, controllerId, event)
    discard self.processRightTrigger(motionDevice, controllerId, event)
  true

proc isDeviceRegistered(self: GameControllerHandler_Android, deviceId: int32): bool {.impl: "gamecontrollerhandlerandroid_isDeviceRegistered".} =
  deviceId in self.deviceIds

proc registerDevice(self: var GameControllerHandler_Android, deviceId: int32): int32 {.impl: "gamecontrollerhandlerandroid_registerDevice".} =
  let slot = int32(self.deviceIds.len)
  self.deviceIds[deviceId] = slot
  GameControllerManager.sGamePadManager.setGameControllerConnected(slot, true)
  let size = slot + 1
  self.unk38.setLen(size)
  self.unk44.setLen(size)
  self.unk50.setLen(size)
  self.unk5c.setLen(size)
  self.leftTrigger.setLen(size)
  self.rightTrigger.setLen(size)
  self.unk80.setLen(size)
  self.unk8c.setLen(size)
  self.dpadX.setLen(size)
  self.dpadY.setLen(size)
  slot

proc getGameControllerId(self: var GameControllerHandler_Android, deviceId: int32): int32 {.impl: "gamecontrollerhandlerandroid_getGameControllerId".} =
  if deviceId == 0:
    return -1
  if deviceId in self.deviceIds:
    return self.deviceIds.getOrDefault(deviceId)
  self.registerDevice(deviceId)

proc processSwipeInput(self: var GameControllerHandler_Android, controllerId: int32, event: pointer): bool {.impl: "gamecontrollerhandlerandroid_processSwipeInput".} =
  let action = aMotionEventGetAction(event) and 0xff
  let lastX = GameControllerHandler_Android.swipeLastX
  if action == 1:
    let absX = abs(GameControllerHandler_Android.swipeX)
    let absY = abs(GameControllerHandler_Android.swipeY)
    var button: int32
    if 100.0'f32 < absX or 100.0'f32 < absY:

      if not (absX > absY):
        button = if not (GameControllerHandler_Android.swipeY > 0.0'f32): 0x12 else: 0x11
      else:
        button = if not (GameControllerHandler_Android.swipeX > 0.0'f32): 0x10 else: 0xf
    else:
      button = 0xe
    GameControllerManager.sGamePadManager.feedButton(controllerId, button, GameControllerButtonState(1), true)
    GameControllerManager.sGamePadManager.feedButton(controllerId, button, GameControllerButtonState(0), true)
    GameControllerHandler_Android.swipeLastX = -1.0'f32
    GameControllerHandler_Android.swipeLastY = -1.0'f32
    GameControllerHandler_Android.swipeX = 0.0'f32
    GameControllerHandler_Android.swipeY = 0.0'f32
  elif action == 2:
    var x = aMotionEventGetRawX(event, 0)
    if not (0.0'f32 > lastX):
      GameControllerHandler_Android.swipeX = (x - GameControllerHandler_Android.swipeLastX) + GameControllerHandler_Android.swipeX
      x = aMotionEventGetRawX(event, 0)
    let lastY = GameControllerHandler_Android.swipeLastY
    GameControllerHandler_Android.swipeLastX = x
    var y = aMotionEventGetRawY(event, 0)
    if not (0.0'f32 > lastY):
      GameControllerHandler_Android.swipeY = (y - GameControllerHandler_Android.swipeLastY) + GameControllerHandler_Android.swipeY
      y = aMotionEventGetRawY(event, 0)
    GameControllerHandler_Android.swipeLastY = y
  true

proc processKeyInput(self: var GameControllerHandler_Android, controllerId: int32, event: pointer): bool {.impl: "gamecontrollerhandlerandroid_processKeyInput".} =
  let controller = GameControllerManager.sGamePadManager.getGameController(controllerId)
  if controller == nil:
    return false
  if aKeyEventGetRepeatCount(event) > 0:
    return false
  let action = aKeyEventGetAction(event)
  let keyCode = aKeyEventGetKeyCode(event)
  discard aKeyEventGetMetaState(event)
  let crete = self.creteControllers.getOrDefault(aInputEventGetDeviceId(event))

  case keyCode
  of 0x13:
    self.dpadY[controllerId] = -1.0'f32
    self.feedDpad(controllerId)
    return true
  of 0x14:
    self.dpadY[controllerId] = 1.0'f32
    self.feedDpad(controllerId)
    return true
  of 0x15:
    self.dpadX[controllerId] = -1.0'f32
    self.feedDpad(controllerId)
    return true
  of 0x16:
    self.dpadX[controllerId] = 1.0'f32
    self.feedDpad(controllerId)
    return true
  else:
    discard
  let button = if crete: self.convertAndroidCreteKeyCodeToGamePadButtonId(keyCode)
    else: self.convertAndroidKeyCodeToGamePadButtonId(keyCode)
  if button == -1:
    return false
  GameControllerManager.sGamePadManager.feedButton(controllerId, button, GameControllerButtonState(int32(action == 0)), true)
  true

proc processMotionInput(self: var GameControllerHandler_Android, controllerId: int32, event: pointer): bool {.impl: "gamecontrollerhandlerandroid_processMotionInput".} =
  let deviceId = aInputEventGetDeviceId(event)
  self.dpadX[controllerId] = aMotionEventGetAxisValue(event, 0xf, 0)
  self.dpadY[controllerId] = aMotionEventGetAxisValue(event, 0x10, 0)
  self.feedDpad(controllerId)
  self.processLeftStickInput(controllerId, event)
  self.processRightStickInput(deviceId, controllerId, event)
  discard self.processLeftTrigger(deviceId, controllerId, event)
  discard self.processRightTrigger(deviceId, controllerId, event)
  true

proc handleDeviceConnected(self: var GameControllerHandler_Android, deviceId: int32) {.impl: "gamecontrollerhandlerandroid_handleDeviceConnected".} =
  if deviceId == 0:
    return
  let slot = self.getGameControllerId(deviceId)
  if slot != -1:
    GameControllerManager.sGamePadManager.setGameControllerConnected(slot, true)

proc handleDeviceDisconnected(self: var GameControllerHandler_Android, deviceId: int32) {.impl: "gamecontrollerhandlerandroid_handleDeviceDisconnected".} =
  if deviceId == 0:
    return
  let slot = self.getGameControllerId(deviceId)
  if slot != -1:
    GameControllerManager.sGamePadManager.setGameControllerConnected(slot, false)
    self.deviceIds.del(deviceId)
    self.creteControllers.del(deviceId)

proc setIsCreteController(self: var GameControllerHandler_Android, deviceId: int32, isCrete: bool) {.impl: "gamecontrollerhandlerandroid_setIsCreteController".} =
  self.creteControllers[deviceId] = isCrete

proc convertAndroidKeyCodeToGamePadButtonId(self: var GameControllerHandler_Android, keyCode: int32): int32 {.impl: "gamecontrollerhandlerandroid_convertAndroidKeyCodeToGamePadButtonId".} =
  case keyCode
  of 4: 0xc
  of 0x13 .. 0x16: keyCode - 0xf
  of 0x52: 0xd
  of 0x60: 0
  of 0x61: 1
  of 0x63: 2
  of 0x64: 3
  of 0x66: 10
  of 0x67: 0xb
  of 0x6a: 8
  of 0x6b: 9
  of 0x6c: 0xd
  of 0x6d: 0xc
  of 0xbc .. 0xcb: keyCode - 0xad
  else: -1

proc convertAndroidCreteKeyCodeToGamePadButtonId(self: var GameControllerHandler_Android, keyCode: int32): int32 {.impl: "gamecontrollerhandlerandroid_convertAndroidCreteKeyCodeToGamePadButtonId".} =
  case keyCode
  of 0xbc .. 0xcb: keyCode - 0xad
  of 0x60 .. 0x63: keyCode - 0x60
  of 0x64: 10
  of 0x65: 0xb
  of 0x66: 0xc
  of 0x67: 0xd
  of 0x68: 8
  of 0x69: 9
  of 0x13 .. 0x16: keyCode - 0xf
  else: -1

proc feedDpad(self: var GameControllerHandler_Android, controllerId: int32) {.impl: "gamecontrollerhandlerandroid_feedDpad".} =
  if controllerId < 0 or controllerId >= self.dpadX.len:
    return
  if fne(self.dpadX[controllerId], self.unk80[controllerId]) or fne(self.dpadY[controllerId], self.unk8c[controllerId]):
    if GameControllerManager.sGamePadManager.getGameController(controllerId) != nil:
      feedAxisButtons(controllerId, self.unk80[controllerId], self.dpadX[controllerId], 6)
      feedAxisButtons(controllerId, self.unk8c[controllerId], self.dpadY[controllerId], 4)
    self.unk80[controllerId] = self.dpadX[controllerId]
    self.unk8c[controllerId] = self.dpadY[controllerId]

proc processDpadInput(self: var GameControllerHandler_Android, controllerId: int32, event: pointer) {.impl: "gamecontrollerhandlerandroid_processDpadInput".} =
  self.dpadX[controllerId] = aMotionEventGetAxisValue(event, 0xf, 0)
  self.dpadY[controllerId] = aMotionEventGetAxisValue(event, 0x10, 0)
  self.feedDpad(controllerId)

proc processLeftStickInput(self: var GameControllerHandler_Android, controllerId: int32, event: pointer) {.impl: "gamecontrollerhandlerandroid_processLeftStickInput".} =
  let rawX = aMotionEventGetAxisValue(event, 0, 0)
  let rawY = aMotionEventGetAxisValue(event, 1, 0)
  var outX = 0'f32
  var outY = 0'f32
  let absX = abs(rawX)
  if cast[float32](0x3e19999a'u32) < absX:
    outX = ((rawX / absX) * cast[float32](0x3f969696'u32)) * (absX + cast[float32](0xbe19999a'u32))
  let absY = abs(rawY)
  if cast[float32](0x3e19999a'u32) < absY:
    outY = ((rawY / absY) * cast[float32](0x3f969696'u32)) * (absY + cast[float32](0xbe19999a'u32))
  let negY = -outY
  let tenth = cast[float32](0x3dcccccd'u32)
  if tenth < abs(outX) or tenth < abs(negY):
    if GameControllerManager.sGamePadManager.getGameController(controllerId) == nil:
      return
    GameControllerManager.sGamePadManager.feedStick(controllerId, 0, GameControllerStickState(1), outX, negY)
  else:
    if GameControllerManager.sGamePadManager.getGameController(controllerId) == nil:
      return
    GameControllerManager.sGamePadManager.feedStick(controllerId, 0, GameControllerStickState(2), 0'f32, 0'f32)

proc processRightStickInput(self: var GameControllerHandler_Android, deviceId: int32, controllerId: int32, event: pointer) {.impl: "gamecontrollerhandlerandroid_processRightStickInput".} =
  var x, y: float32
  if self.creteControllers.getOrDefault(deviceId):
    x = aMotionEventGetAxisValue(event, 0xc, 0)
    y = aMotionEventGetAxisValue(event, 0xd, 0)
  else:
    let z = aMotionEventGetAxisValue(event, 0xb, 0)
    let rx = aMotionEventGetAxisValue(event, 0xc, 0)
    x = rx + z
    let rz = aMotionEventGetAxisValue(event, 0xe, 0)
    let ry = aMotionEventGetAxisValue(event, 0xd, 0)
    y = ry + rz
  let length = sqrt(y * y + x * x)
  var outX = 0'f32
  var outY = 0'f32
  if cast[float32](0x3e19999a'u32) < length:
    let inverse = 1'f32 / length
    let shrink = cast[float32](0x3f59999a'u32)
    let scaledX = (x * inverse) * shrink
    let scaledY = (inverse * -y) * shrink
    let scaledLength = sqrt(scaledY * scaledY + scaledX * scaledX)
    if cast[float32](0x38d1b717'u32) <= scaledLength:
      let back = 1'f32 / scaledLength
      outX = (scaledX * back) * length
      outY = (scaledY * back) * length
  let limit = cast[float32](0x3a83126f'u32)
  if limit < abs(outX) or limit < abs(outY):
    if GameControllerManager.sGamePadManager.getGameController(controllerId) == nil:
      return
    GameControllerManager.sGamePadManager.feedStick(controllerId, 1, GameControllerStickState(1), outX, outY)
  else:
    if GameControllerManager.sGamePadManager.getGameController(controllerId) == nil:
      return
    GameControllerManager.sGamePadManager.feedStick(controllerId, 1, GameControllerStickState(2), 0'f32, 0'f32)

proc processLeftTrigger(self: var GameControllerHandler_Android, deviceId: int32, controllerId: int32, event: pointer): bool {.impl: "gamecontrollerhandlerandroid_processLeftTrigger".} =
  let axis = if self.creteControllers.getOrDefault(deviceId): 0xb'i32 else: 0x17'i32
  let value = aMotionEventGetAxisValue(event, axis, 0)
  if feq(value, self.leftTrigger[controllerId]):
    return false
  if GameControllerManager.sGamePadManager.getGameController(controllerId) != nil:
    GameControllerManager.sGamePadManager.feedTrigger(controllerId, 0, value)
  self.leftTrigger[controllerId] = value
  true

proc processRightTrigger(self: var GameControllerHandler_Android, deviceId: int32, controllerId: int32, event: pointer): bool {.impl: "gamecontrollerhandlerandroid_processRightTrigger".} =
  let axis = if self.creteControllers.getOrDefault(deviceId): 0xe'i32 else: 0x16'i32
  let value = aMotionEventGetAxisValue(event, axis, 0)
  if feq(value, self.rightTrigger[controllerId]):
    return false
  if GameControllerManager.sGamePadManager.getGameController(controllerId) != nil:
    GameControllerManager.sGamePadManager.feedTrigger(controllerId, 1, value)
  self.rightTrigger[controllerId] = value
  true

proc normalizeAxisWithDeadzone(self: var GameControllerHandler_Android, value: float32, deadzone: float32): float32 {.impl: "gamecontrollerhandlerandroid_normalizeAxisWithDeadzone".} =
  let a = abs(value)
  if deadzone < a:
    return ((a - deadzone) * (value / a)) / (1'f32 - deadzone)
  0

proc normalizeAxesWithDeadzone(self: var GameControllerHandler_Android, x: var float32, y: var float32, deadzone: float32) {.impl: "gamecontrollerhandlerandroid_normalizeAxesWithDeadzone".} =
  let len = sqrt(y * y + x * x)
  if len > deadzone:
    let inv = 1'f32 / len
    x = x * inv
    y = y * inv
    let range = 1'f32 - deadzone
    x = x * range
    y = range * y
    let scaled = sqrt(y * y + x * x)
    if scaled >= 0.0001'f32:
      let f = 1'f32 / scaled
      x = x * f * len
      y = f * y * len
      return
  x = 0'f32
  y = 0'f32

proc destruct(self: var GameControllerHandler_Android) {.impl: "gamecontrollerhandlerandroid_destruct".} =
  self = default(GameControllerHandler_Android)
