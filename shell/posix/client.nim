import api, imports
import ./clock
import platform, gl, audio
import ../gamepad

type Touch = object
  active: bool
  id: int32
  x, y: int16

var
  importJob: ImportJob
  client: AppPlatformPosix
  touches: array[12, Touch]
  appliedInterval = -1'i32
  focused = true

proc releaseTouches() =
  for slot, touch in touches.mpairs:
    if touch.active:
      Multitouch.feed('\1', '\0', touch.x, touch.y, int32(slot))
      touch.active = false

proc feedTouch*(id, action, x, y: int32) =
  if client == nil or client.paused:
    return
  if action == 3:
    releaseTouches()
    return
  if id < 0:
    return
  var slot = -1
  for i, touch in touches:
    if touch.active and touch.id == id:
      slot = i
      break
    if action == 0 and not touch.active and slot == -1:
      slot = i
  if slot == -1:
    return
  let px = int16(clamp(x, -32768, 32767))
  let py = int16(clamp(y, -32768, 32767))
  case action
  of 0: Multitouch.feed('\1', '\1', px, py, int32(slot))
  of 1: Multitouch.feed('\1', '\0', px, py, int32(slot))
  of 2: Multitouch.feed('\0', '\0', px, py, int32(slot))
  else: return
  touches[slot] = Touch(active: action != 1, id: id, x: px, y: py)

proc feedBack*() =
  if client != nil and not client.paused:
    DeviceButtons.feedButton(0, DeviceButtonState(1))
    DeviceButtons.feedButton(0, DeviceButtonState(0))

proc keyboardCode(code: int32): int32 =
  case code
  of 7 .. 16: code - 7 + 48
  of 19: 38
  of 20: 40
  of 21: 37
  of 22: 39
  of 23, 66, 160: 13
  of 29 .. 54: code - 29 + 65
  of 55: 188
  of 56: 190
  of 57, 58: 18
  of 59, 60: 16
  of 61: 9
  of 62: 32
  of 67: 8
  of 68: 192
  of 69: 189
  of 70: 187
  of 71: 219
  of 72: 221
  of 73: 220
  of 74: 186
  of 75: 222
  of 76: 191
  of 92: 33
  of 93: 34
  of 111: 27
  of 112: 46
  of 113, 114: 17
  of 115: 20
  of 122: 36
  of 123: 35
  of 124: 45
  of 131 .. 142: code - 131 + 112
  of 144 .. 153: code - 144 + 96
  else: 0

proc feedKey*(androidKey: int32, down: bool) =
  if client == nil or client.paused:
    return
  if androidKey == 4:
    if down: feedBack()
    return
  let key = keyboardCode(androidKey)
  if key != 0:
    Keyboard.inputs.add KeyboardInput(state: int32(down), key: uint8(key))
    Keyboard.states[key] = int32(down)

proc feedGamepadDevice*(deviceId: int32, connected, crete: bool) =
  if client != nil:
    gamepadConnect(deviceId, connected, crete)

proc feedGamepadKey*(deviceId, code: int32, down: bool) =
  if client != nil and not client.paused:
    gamepadAndroidKey(deviceId, code, down)

proc feedGamepadButton*(deviceId, button: int32, down: bool) =
  if client != nil and not client.paused:
    gamepadButton(deviceId, button, down)

proc feedGamepadMotion*(deviceId: int32, lx, ly, rx, ry, lt, rt, hx, hy: float32) =
  if client != nil and not client.paused:
    gamepadAndroidMotion(deviceId, lx, ly, rx, ry, lt, rt, hx, hy)

proc feedGamepadAxis*(deviceId, axis, value: int32) =
  if client != nil and not client.paused:
    let norm = clamp(float32(value) / 32767'f32, -1'f32, 1'f32)
    gamepadAxis(deviceId, axis, norm)

proc releaseInputs() =
  releaseTouches()
  gamepadReleaseAll()
  for key, state in Keyboard.states.mpairs:
    if state != 0:
      Keyboard.inputs.add KeyboardInput(state: 0, key: uint8(key))
      state = 0

proc feedText*(text: string) =
  if client != nil and not client.paused and client.keyboardVisible:
    client.game.setTextboxText(text)

proc feedCaret*(pos: int32) =
  if client != nil and not client.paused and client.keyboardVisible and pos >= 0:
    Keyboard.inputCaretLocation.add pos

proc engineContext(self: AppPlatformPosix): var AppContext =
  cast[ptr AppContext](addr self.engine.display)[]

proc attachDisplay(self: AppPlatformPosix) =
  appliedInterval = -1
  self.engine.display = eglDisplay()
  self.engine.surface = eglSurface(0x3059)
  self.engine.unk18 = 1
  self.engine.hasDisplay = true
  self.getAppLifecycleContext().setHasGraphicsContext(true)

proc clientResize*(width, height, dpi: int32) =
  if client == nil or width <= 0 or height <= 0:
    return
  client.engine.width = width
  client.engine.height = height
  client.densityDpi = max(1'i32, dpi)
  appliedInterval = -1
  client.engine.display = eglDisplay()
  client.engine.surface = eglSurface(0x3059)
  client.hardwareInformation.unk24 = width
  client.hardwareInformation.unk28 = height
  client.game.setUISizeAndScale(width, height, 0'f32)
  client.game.setRenderingSize(width, height)

proc clientStart*(region, packageName: string, width, height, dpi: int32, platform: AppPlatformPosix = nil, deviceModel = "Linux") =
  if client != nil:
    clientResize(width, height, dpi)
    return
  client = platform
  if client == nil: new(client)
  client.initPlatform(region, packageName, deviceModel, width, height, dpi)
  nbStaticInit()
  installGlHooks()
  GameControllerManager.sGamePadManager.setMaxGameControllerButtons(0x1f'u32)
  client.initialize()
  client.game = newMinecraftGame(0, nil)
  client.engine.game = cast[pointer](client.game)
  client.fireAppFocusGained()
  client.getAppLifecycleContext().setHasWindowFocus(focused)
  client.game.audioEngineOn()
  if focused: client.game.unMuteAudio()
  client.attachDisplay()
  App(client.game).init(client.engineContext())
  clientResize(width, height, dpi)

proc clientContextLost*() =
  if client == nil:
    return
  client.fireAppSuspended()
  installGlHooks()
  client.attachDisplay()
  App(client.game).changeContext(client.engineContext())
  client.game.setRenderingSize(client.engine.width, client.engine.height)

proc clientFocus*(hasFocus: bool) =
  focused = hasFocus
  if client == nil:
    return
  client.getAppLifecycleContext().setHasWindowFocus(hasFocus)
  if not hasFocus:
    releaseInputs()
    client.game.muteAudio()
  elif not client.paused:
    client.game.unMuteAudio()

proc clientPause*() =
  if client == nil or client.paused:
    return
  client.paused = true
  releaseInputs()
  client.fireAppFocusLost()
  client.fireAppPaused()
  client.game.muteAudio()
  pauseAudio(true)

proc clientResume*() =
  if client == nil or not client.paused:
    return
  client.paused = false
  client.fireAppFocusGained()
  pauseAudio(false)
  if focused: client.game.unMuteAudio()

proc clientLowMemory*() =
  if client != nil:
    client.fireLowMemory()

proc acceptImport*(path, name: string): bool =
  if client == nil or client.paused or client.game.clientInstances.len == 0 or importJob != nil:
    return false
  importJob = startImport(path)
  importJob.name = name
  true

when defined(android):
  proc multiplayerNetwork*(): NetworkHandler =
    if client == nil or client.destroyRequested or client.game == nil: return
    let game = client.game
    if game.clientInstances.len == 0 or game.isHostingLocalDedicatedServer(): return
    let session = game.getPrimaryClientInstance().getServerData()
    if session == nil or not session.isOnlineClient(): return
    let network = session.getNetworkHandler()
    if network != nil and network.connections.len > 0:
      return network

  proc mobileImport(path, name: cstring): cint {.cdecl, exportc: "synImport".} =
    cint(acceptImport($path, $name))

proc clientFrame*(): bool =
  if client == nil or client.paused:
    return true
  if client.destroyRequested:
    return false
  let lifecycle = addr client.getAppLifecycleContext()
  if lifecycle[].canRender():
    discard client.drainMainQueue()
  var task: proc () {.closure, raises: [].}
  while AppPlatform_android.nativeCallQueue.tryDequeue(task):
    task()
  client.game.update()
  let interval = int32(Options.mOptions[OptionID.maxFramerate].getInt() == 0)
  if interval != appliedInterval:
    if not eglSwapInterval(client.engine.display, interval):
      shellLog("could not set swap interval to " & $interval)
    appliedInterval = interval
  if importJob != nil and importJob.done:
    client.game.finishImport(importJob)
    if importJob.error.len > 0:
      shellLog("import failed " & importJob.name & " " & importJob.error, 6)
    else:
      shellLog("imported " & importJob.name)
    importJob = nil
  lifecycle[].advanceFrame()
  not client.destroyRequested and not client.game.wantToQuit()

proc clientStop*() =
  if client == nil:
    return
  clientPause()
  client.fireAppSuspended()
  importJob = nil
  client.game.destruct()
  client.game = nil
  client.engine.game = nil
  client.teardown()
  closeAudio()
  client = nil
  AppPlatform_android23.assetManager = nil
  focused = true
