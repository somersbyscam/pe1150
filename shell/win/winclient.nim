import api
import ui/core/uicoretypes
from ui/components/texteditcomponent import editTextAt
import winbase, winwindow, wingl, winglhooks, winimage, winshell, winfile, windialog, wingamepad
import ../sound/fmodsound

export winwindow, winglhooks, fmodsound, winshell

type
  ClientConfig* = object
    shell*: ShellConfig
    title*: string
    width*, height*: int32
    visible*: bool
    profile*: GlProfile
    presentation*: GlPresentation
    phone*: bool
    suspendOnMinimize*: bool
    sound*: SoundSetup
  ProfilerScope = object
    parent: ptr ProfilerScope
    time: float64
    frameTime: float64
    scope: int32
  AppPlatformWinClient* = ref object of AppPlatformWin
    config*: ClientConfig
    window*: Window
    engine*: MC_ENGINE
    game*: MinecraftGame
    initialized*: bool
    finishing: bool
    destroyRequested*: bool
    windowReady: bool
    paused*: bool
    pointerHidden*: bool
    textCaret: int32
    localClipboard: string
    pointerX*, pointerY*: int32
    frames*: int
    wantFullscreen: int32
    picks: seq[tuple[settings: FilePickerSettings, image: ImagePickingCallback]]
    pickAnswer*: proc (save: bool, settings: FilePickerSettings, path: var string): bool {.closure, raises: [].}

    log*: proc (text: string) {.nimcall, raises: [].}

var client*: AppPlatformWinClient

proc note(self: AppPlatformWinClient, text: string) =
  if self.log != nil:
    self.log(text)

method getScreenWidth*(self: AppPlatformWinClient): int32 = self.engine.width
method getScreenHeight*(self: AppPlatformWinClient): int32 = self.engine.height
method getPixelsPerMillimeter*(self: AppPlatformWinClient): float32 = float32(max(self.window.dpi, 96)) / 25.4'f32

method getPlatformType*(self: AppPlatformWinClient): int32 =
  if self.config.phone: 1 else: 0
method getPlatformUIScalingRules*(self: AppPlatformWinClient): UIScalingRules =
  if self.config.phone: UIScalingRules.PocketAndroid else: UIScalingRules.Desktop
method getEdition*(self: AppPlatformWinClient): string =
  if self.config.phone: "pocket" else: "win10"
method getBuildPlatform*(self: AppPlatformWinClient): int32 =
  if self.config.phone: 1 else: 7
method useXboxControlHelpers*(self: AppPlatformWinClient): bool =
  not self.config.phone
method supportsFilePicking*(self: AppPlatformWinClient): bool =
  not self.config.phone
method pickFile*(self: AppPlatformWinClient, settings: var FilePickerSettings) =
  self.picks.add (settings, ImagePickingCallback(nil))
method setFullscreenMode*(self: AppPlatformWinClient, mode: FullscreenMode) =
  self.wantFullscreen = if int32(mode) == 1: 1 else: 0
method supportsVibration*(self: AppPlatformWinClient): bool = false
method vibrate*(self: AppPlatformWinClient, milliseconds: int32) = discard
method supportsClipboard*(self: AppPlatformWinClient): bool = true
method hasHardwareBackButton*(self: AppPlatformWinClient): bool = false

method setClipboard*(self: AppPlatformWinClient, text: string) =
  if self.window.visible:
    discard setClipboardText(self.window, text)
  else:
    self.localClipboard = text

method setWindowText*(self: AppPlatformWinClient, text: string) =
  setTitle(self.window, text)

method setWindowSize*(self: AppPlatformWinClient, width: int32, height: int32) =
  if self.window.visible:
    setClientSize(self.window, width, height)

method hideMousePointer*(self: AppPlatformWinClient) =
  self.pointerHidden = true
  setCursorHidden(self.window, true)

method showMousePointer*(self: AppPlatformWinClient) =
  self.pointerHidden = false
  setCursorHidden(self.window, false)

method showKeyboard*(self: AppPlatformWinClient, text: string, maxLength: int32, limitInput: bool, numbersOnly: bool, multiline: bool, pos: Vec2) =
  AppPlatform_showKeyboard(self, text, maxLength, limitInput, numbersOnly, multiline, pos)
  self.textCaret = Util.utf8len(text, true)
  Keyboard.inputCaretLocation.add self.textCaret

method updateTextBoxText*(self: AppPlatformWinClient, text: string) =
  self.textCaret = Util.utf8len(text, true)
  Keyboard.inputCaretLocation.add self.textCaret

method hideKeyboard*(self: AppPlatformWinClient) =
  AppPlatform_hideKeyboard(self)

method pickImage*(self: AppPlatformWinClient, callback: ImagePickingCallback) =
  var settings = initFilePickerSettings()
  settings.setPickerTitle(I18n.get("skins.picker.custom.button"))
  settings.addFileDescription("png", "PNG", true)
  self.picks.add (settings, callback)

method launchUri*(self: AppPlatformWinClient, uri: string) =
  self.note("launchUri " & uri & ": nothing is opened")

method finish*(self: AppPlatformWinClient) =
  self.destroyRequested = true

method swapBuffers*(self: AppPlatformWinClient) =
  if self.appLifecycleContext.canRender():
    var discardAll = [0x1801'u32, 0x1802'u32]
    Mce.glInvalidateFramebufferMCE(0x8d40, 2, addr discardAll[0])
    var timer: ProfilerScope
    timer.scope = 0x17
    timer.parent = cast[ptr ProfilerScope](MinecraftGame.profilerScopeTop)
    MinecraftGame.profilerScopeTop = addr timer
    let begin = getTimeS()
    timer.time = -begin
    timer.frameTime = -begin
    if timer.parent != nil:
      timer.parent.time = begin + timer.parent.time
    let vsync = MceRendererSettings.instance.unk30 and Options.mOptions[OptionID.maxFramerate].getInt() == 0
    discard eglSwapInterval(self.engine.display, int32(vsync))
    discard eglSwapBuffers(self.engine.display, self.engine.surface)
    var discardColor = [0x1800'u32]
    Mce.glInvalidateFramebufferMCE(0x8d40, 1, addr discardColor[0])
    let finish = getTimeS()
    timer.time = finish + timer.time
    timer.frameTime = finish + timer.frameTime
    if timer.parent != nil:
      timer.parent.time = timer.parent.time - finish
    MinecraftGame.profilerScopeTop = cast[pointer](timer.parent)
    ProfilerLite.gProfilerLiteInstance.endScope(ProfilerLiteScope(timer.scope), timer.time, timer.frameTime)

proc engineContext(self: AppPlatformWinClient): var AppContext =
  cast[ptr AppContext](addr self.engine.display)[]

proc engineInitDisplay(self: AppPlatformWinClient) =
  self.engine.display = addr self.window
  self.engine.unk18 = 1
  self.engine.surface = self.window.hwnd
  self.engine.width = if glHookOffscreen.fbo != 0: glHookOffscreen.width else: self.window.width
  self.engine.height = if glHookOffscreen.fbo != 0: glHookOffscreen.height else: self.window.height
  self.getAppLifecycleContext().setHasGraphicsContext(true)
  if self.engine.hasDisplay:
    App(self.game).changeContext(self.engineContext())
    self.game.setRenderingSize(self.engine.width, self.engine.height)
  self.engine.hasDisplay = true

proc engineTermDisplay(self: AppPlatformWinClient) =
  if self.engine.unk18 != 0:
    self.fireAppSuspended()
  self.engine.display = nil
  self.engine.unk18 = 0
  self.engine.surface = nil

proc engineHandleCmd*(self: AppPlatformWinClient, cmd: int32) =
  let game = self.game
  case cmd
  of 1:
    if self.engine.game == nil:
      self.engine.unk11 = true
    elif self.windowReady:
      self.engineInitDisplay()
      game.unMuteAudio()
  of 2:
    self.engineTermDisplay()
  of 9:
    self.fireLowMemory()
  of 11:
    if self.engine.game != nil:
      self.fireAppFocusGained()
      game.audioEngineOn()
      game.unMuteAudio()
  of 13:
    if self.engine.game != nil:
      self.fireAppFocusLost()
      self.fireAppPaused()
      game.muteAudio()
  of 14:
    if self.engine.game != nil:
      game.audioEngineOff()
  else:
    discard

proc windowFocusChanged*(self: AppPlatformWinClient, hasFocus: bool) =
  let self {.cursor.} = self
  discard innerEnqueue[proc () {.closure, raises: [].}](AppPlatform_android.nativeCallQueue, proc () {.closure, raises: [].} =
    self.getAppLifecycleContext().setHasWindowFocus(hasFocus)
    let game = cast[MinecraftGame](self.engine.game)
    if game != nil:
      if hasFocus:
        game.unMuteAudio()
      else:
        game.muteAudio())

proc createGame(self: AppPlatformWinClient) =
  self.game = newMinecraftGame(0, nil)
  self.engine.game = cast[pointer](self.game)
  self.fireAppFocusGained()
  self.game.audioEngineOn()
  self.game.unMuteAudio()
  if self.engine.unk11:
    self.engineInitDisplay()

proc drainNativeCalls() =
  var task: proc () {.closure, raises: [].}
  while AppPlatform_android.nativeCallQueue.tryDequeue(task):
    task()

proc feedKey*(key: int32, down: bool) =
  if key <= 0 or key > 255:
    return
  if key == 0x7a and client != nil and not client.config.phone:

    if down and client.initialized and client.game != nil:
      let options = client.game.getOptions()
      options.setFullscreen(not options.getFullscreen())
      Options.save()
    return
  Keyboard.inputs.add KeyboardInput(state: int32(down), key: uint8(key))
  Keyboard.states[key] = int32(down)

proc feedText*(text: string) =
  Keyboard.feedText(text, false, 0)

proc feedBack*() =
  DeviceButtons.feedButton(0, DeviceButtonState(1))
  DeviceButtons.feedButton(0, DeviceButtonState(0))

proc clampCoord(v: int32): int16 =
  int16(max(-32768, min(32767, v)))

proc feedMouseMove*(x, y: int32) =
  if client != nil:
    client.pointerX = x
    client.pointerY = y
  Mouse.feed('\0', '\0', clampCoord(x), clampCoord(y), 0, 0)

proc feedMouseDelta*(dx, dy: int32) =
  if dx == 0 and dy == 0:
    return
  Mouse.feedRelative('\0', '\0', clampCoord(dx), clampCoord(dy))

proc feedMouseButton*(button: int32, down: bool, x, y: int32) =
  if button < 1 or button > 3:
    return
  if client != nil:
    client.pointerX = x
    client.pointerY = y
  Mouse.feed(char(button), (if down: '\1' else: '\0'), clampCoord(x), clampCoord(y), 0, 0)

proc feedMouseWheel*(delta: int32) =
  let x = if client != nil: client.pointerX else: 0'i32
  let y = if client != nil: client.pointerY else: 0'i32
  Mouse.feed('\4', cast[char](int8(max(-127, min(127, delta)))), clampCoord(x), clampCoord(y), 0, 0)

proc feedTouch*(pointerId: int32, action: int32, x, y: int32) =
  case action
  of 0: Multitouch.feed('\1', '\1', clampCoord(x), clampCoord(y), pointerId)
  of 1: Multitouch.feed('\1', '\0', clampCoord(x), clampCoord(y), pointerId)
  else: Multitouch.feed('\0', '\0', clampCoord(x), clampCoord(y), pointerId)

proc resize*(self: AppPlatformWinClient, width, height: int32) =
  if width <= 0 or height <= 0:
    return
  if glHookOffscreen.fbo != 0:
    resizeOffscreen(glHookOffscreen, width, height)
    if not self.window.fullscreen:
      self.config.width = width
      self.config.height = height
  self.engine.width = width
  self.engine.height = height
  if self.initialized:
    self.game.setUISizeAndScale(width, height, 0'f32)
    self.game.setRenderingSize(width, height)
    if self.log != nil:
      self.note("window " & $width & "x" & $height & " gui scale " & $GuiData.getGuiScale() &
        " offset " & $self.game.getOptions().getGuiScale())

proc applyFullscreen(self: AppPlatformWinClient, on: bool) =
  if on == self.window.fullscreen:
    return
  setFullscreen(self.window, on)
  if self.window.fullscreen != on:
    return
  if glHookOffscreen.fbo != 0:
    let place = monitorPlace(self.window)
    let width = if on: place.width else: self.config.width
    let height = if on: place.height else: self.config.height
    self.resize(width, height)
  self.note("window: full screen " & (if on: "on" else: "off") & ", " & $self.engine.width & "x" & $self.engine.height)

proc pickedDirectory(): string =
  "/picked"

proc answerPick(self: AppPlatformWinClient, settings: FilePickerSettings, image: ImagePickingCallback) =
  let save = int32(settings.getPickerType()) == 2
  var native = ""
  var picked = false
  if self.pickAnswer != nil:
    picked = self.pickAnswer(save, settings, native)
  elif self.config.visible:
    var kinds: seq[FileKind]
    for d in settings.getFileDescriptions():
      kinds.add (d.extension, d.description)

    self.windowFocusChanged(false)
    native = fileDialog(self.window.hwnd, save, settings.getPickerTitle(), kinds, int(settings.defaultFileDescription),
      settings.getDefaultFileName())
    self.windowFocusChanged(true)
    picked = native.len != 0
  else:
    self.note("file picker: a hidden window shows no dialog and the run has no answer, cancelled")
  if not picked or native.len == 0:
    self.note("file picker: cancelled")
    if image != nil:
      image.onImagePickingCanceled()
    return
  discard createDirectoryW(widen(toNative(pickedDirectory())).p, nil)
  if image != nil:

    let path = pickedDirectory() & "/skin-" & $getCurrentProcessId() & ".png"
    let target = widen(toNative(path))
    if copyFileW(widen(native).p, target.p, 1) == 0:
      image.onImagePickingCanceled()
      return
    image.onImagePickingSuccess(path)
    discard deleteFileW(target.p)
    return
  var name = native
  for i in countdown(native.high, 0):
    if native[i] in {'\\', '/'}:
      name = native.substr(i + 1)
      break
  let inside = pickedDirectory() & "/" & name
  discard deleteFileW(widen(toNative(inside)).p)
  self.note("file picker: " & (if save: "save to " else: "open ") & native)
  var answered = settings
  if save:

    let done = settings.onOperationComplete
    answered.onOperationComplete = proc (success: bool) {.closure, raises: [].} =
      if success:
        discard copyFileW(widen(toNative(inside)).p, widen(native).p, 0)
      discard deleteFileW(widen(toNative(inside)).p)
      if done != nil:
        done(success)
  elif copyFileW(widen(native).p, widen(toNative(inside)).p, 0) == 0:
    self.note("file picker: the file can not be read: " & native)
    return
  if settings.onFilePicked != nil:
    settings.onFilePicked(answered, inside)

proc minimize*(self: AppPlatformWinClient, minimized: bool) =
  if minimized == self.paused:
    return
  self.paused = minimized
  if minimized:
    self.engineHandleCmd(13)
    self.engineHandleCmd(14)
    if self.config.suspendOnMinimize:
      self.engineHandleCmd(2)
  else:
    self.engineHandleCmd(11)
    if self.config.suspendOnMinimize:
      self.engineHandleCmd(1)

type DesktopClient = AppPlatformWinClient

proc clipboardText(self: DesktopClient): string =
  if self.window.visible: getClipboardText(self.window) else: self.localClipboard

include ../desktop/textinput

proc releaseInput(self: AppPlatformWinClient) =
  releaseWinGamepads()
  for key in 1 .. 255:
    if Keyboard.states[key] != 0:
      feedKey(int32(key), false)
  for button in 1'i32 .. 3'i32:
    if Mouse.isButtonDown(button):
      feedMouseButton(button, false, self.pointerX, self.pointerY)

proc handleEvent*(self: AppPlatformWinClient, event: WinEvent) =
  case event.kind
  of weKey:
    if self.editKey(event.code, event.down): return
    if not event.repeat:
      feedKey(event.code, event.down)
  of weChar:
    self.typeText(event.code, event.text)
  of weMouseMove:
    if not self.pointerHidden:
      feedMouseMove(event.x, event.y)
  of weMouseLeave:
    if not self.pointerHidden:

      Mouse.instance.inputs.add MouseAction(x: -1, y: -1)
  of weMouseRaw:
    if self.pointerHidden:
      feedMouseDelta(event.x, event.y)
  of weMouseButton:
    feedMouseButton(event.code, event.down, event.x, event.y)
  of weMouseWheel:
    feedMouseWheel(event.code)
  of weFocus:
    if not event.down:
      self.releaseInput()
    self.windowFocusChanged(event.down)
  of weMinimize:
    if event.down:
      self.releaseInput()
    self.minimize(event.down)
  of weClose:
    if self.game != nil:
      self.game.quit()
    else:
      self.destroyRequested = true

proc clientStart*(config: ClientConfig, log: proc (text: string) {.nimcall, raises: [].}): AppPlatformWinClient =
  quietErrors()
  installWinHooks(config.shell)
  installImageHooks()
  installFmodHooks(config.sound)
  new(result)
  initAppPlatformWin(result, if config.shell.region.len != 0: config.shell.region else: "en_US")
  result.config = config
  result.wantFullscreen = -1
  result.log = log
  result.engine.width = config.width
  result.engine.height = config.height
  client = result
  nbStaticInit()
  let reason = createWindow(result.window, WindowConfig(title: config.title, width: config.width, height: config.height,
    visible: config.visible, profile: config.profile, esMajor: (if config.presentation == gpEs3: 3 else: 2)))
  if reason.len != 0:
    quit("shell: " & reason, 73)
  let missing = loadGl(result.window.profile)
  if missing.len != 0:
    quit("shell: " & missing, 73)
  glHookLog = log
  glHookWindow = addr result.window
  if not config.visible:
    let failed = createOffscreen(glHookOffscreen, config.width, config.height)
    if failed.len != 0:
      quit("shell: " & failed, 73)
    wingl.glBindFramebuffer(0x8d40, glHookOffscreen.fbo)
  installGlHooks(config.presentation)
  result.windowReady = true
  result.hardwareInformation.unk24 = result.getScreenWidth()
  result.hardwareInformation.unk28 = result.getScreenHeight()
  GameControllerManager.sGamePadManager.setMaxGameControllerButtons(0x1f'u32)
  result.initialize()

  result.engineHandleCmd(1)

  if not config.visible:
    result.window.focused = true
    result.windowFocusChanged(true)

proc clientFrame*(self: AppPlatformWinClient): bool =
  for event in pumpMessages(self.window):
    self.handleEvent(event)
  if self.window.focused and not self.window.minimized:
    pollWinGamepads()
  holdPointer(self.window)
  if self.initialized and self.wantFullscreen >= 0:
    let on = self.wantFullscreen == 1
    self.wantFullscreen = -1
    self.applyFullscreen(on)
  if not self.window.minimized and self.engine.hasDisplay and not self.destroyRequested:
    self.window.refreshClientSize()
    if self.engine.width != self.window.width or self.engine.height != self.window.height:
      self.resize(self.window.width, self.window.height)
  if self.initialized and self.picks.len != 0:
    let asked = self.picks
    self.picks.setLen(0)
    for pick in asked:
      self.answerPick(pick.settings, pick.image)
  if not self.isReadyForGameUpdate():
    sleepMs(1)
    return true
  if self.game == nil:
    self.createGame()
  let game = self.game
  if self.destroyRequested:
    self.engineTermDisplay()
    game.destruct()
    self.game = nil
    self.engine.game = nil
    self.teardown()
    return false
  if not self.initialized and self.engine.hasDisplay:
    App(game).init(self.engineContext())
    let holo = game.getPrimaryClientInstance().getHoloInput()
    if holo.holographicMode() == 0:
      game.setUISizeAndScale(self.engine.width, self.engine.height, 0'f32)
    else:
      var uiWidth, uiHeight: uint32
      var uiScale: float32
      holo.getUIScreenWidthHeightScale(uiWidth, uiHeight, uiScale)
      game.setUISizeAndScale(cast[int32](uiWidth), cast[int32](uiHeight), uiScale)
    self.initialized = true
    game.setRenderingSize(self.engine.width, self.engine.height)

    if not self.config.phone and game.getOptions().getFullscreen():
      self.wantFullscreen = 1
  let lifecycle = addr self.getAppLifecycleContext()
  if self.initialized and self.engine.hasDisplay:
    if lifecycle[].canRender():
      discard self.drainMainQueue()
    drainNativeCalls()
    game.update()
    if not lifecycle[].canRender():
      sleepMs(10)
    lifecycle[].advanceFrame()
    inc self.frames
  else:
    sleepMs(0x32)
  if not self.finishing and game.wantToQuit():
    self.finishing = true
    self.destroyRequested = true
  true

proc clientStop*(self: AppPlatformWinClient) =
  soundDeviceClose()
  destroyOffscreen(glHookOffscreen)
  destroyWindow(self.window)
