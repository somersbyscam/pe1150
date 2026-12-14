import winbase, fileopen

{.passL: "-luser32 -lgdi32 -lopengl32".}

type
  WinEventKind* = enum
    weKey
    weChar
    weMouseMove
    weMouseLeave
    weMouseRaw
    weMouseButton
    weMouseWheel
    weFocus
    weMinimize
    weClose
  WinEvent* = object
    kind*: WinEventKind
    code*: int32
    down*: bool
    repeat*: bool
    x*, y*: int32
    text*: string
  GlProfile* = enum
    gpCompat
    gpEs
  WindowConfig* = object
    title*: string
    width*, height*: int32
    visible*: bool
    profile*: GlProfile
    esMajor*: int32
  Window* = object
    hwnd*: Handle
    hdc*: Handle
    hglrc*: Handle
    width*, height*: int32
    dpi*: int32
    visible*: bool
    focused*: bool
    minimized*: bool
    profile*: GlProfile
    cursorHidden*: bool
    grabbed*: bool
    fullscreen*: bool
    rawInput*: bool
    holding*: bool
    holdLast: Point
    clipped: bool
    buttons: uint32
    tracking: bool
    counts*: array[WinEventKind, int]
    restore: Rect
    maximized: WindowPlacement
    swapControl: pointer

  TrackMouseEventData = object
    size: uint32
    flags: uint32
    hwnd: Handle
    hoverTime: uint32
  WndClassExW = object
    size: uint32
    style: uint32
    wndProc: pointer
    clsExtra: int32
    wndExtra: int32
    instance: Handle
    icon: Handle
    cursor: Handle
    background: Handle
    menuName: ptr uint16
    className: ptr uint16
    iconSm: Handle
  Point = object
    x, y: int32
  Rect = object
    left, top, right, bottom: int32
  MinMaxInfo = object
    reserved, maxSize, maxPosition, minTrackSize, maxTrackSize: Point
  WindowPlacement = object
    length, flags, showCmd: uint32
    minPosition, maxPosition: Point
    normalPosition: Rect
  Msg = object
    hwnd: Handle
    message: uint32
    wParam: uint
    lParam: int
    time: uint32
    pt: Point
    private: uint32
  PixelFormatDescriptor = object
    size: uint16
    version: uint16
    flags: uint32
    pixelType: uint8
    colorBits: uint8
    redBits, redShift, greenBits, greenShift, blueBits, blueShift, alphaBits, alphaShift: uint8
    accumBits, accumRedBits, accumGreenBits, accumBlueBits, accumAlphaBits: uint8
    depthBits: uint8
    stencilBits: uint8
    auxBuffers: uint8
    layerType: uint8
    reserved: uint8
    layerMask, visibleMask, damageMask: uint32
  RawInputDevice = object
    usagePage: uint16
    usage: uint16
    flags: uint32
    target: Handle

const
  wsOverlappedWindow = 0x00cf0000'u32
  csOwnDc = 0x20'u32
  cwUseDefault = cast[int32](0x80000000'u32)
  wmMove = 0x0003'u32
  wmSize = 0x0005'u32
  wmGetMinMaxInfo = 0x0024'u32
  wmMouseLeave = 0x02a3'u32
  wmSetFocus = 0x0007'u32
  wmKillFocus = 0x0008'u32
  wmClose = 0x0010'u32
  wmEraseBkgnd = 0x0014'u32
  wmSetCursor = 0x0020'u32
  wmInput = 0x00ff'u32
  wmKeyDown = 0x0100'u32
  wmKeyUp = 0x0101'u32
  wmChar = 0x0102'u32
  wmSysKeyDown = 0x0104'u32
  wmSysKeyUp = 0x0105'u32
  wmSysCommand = 0x0112'u32
  wmMouseMove = 0x0200'u32
  wmLButtonDown = 0x0201'u32
  wmLButtonUp = 0x0202'u32
  wmRButtonDown = 0x0204'u32
  wmRButtonUp = 0x0205'u32
  wmMButtonDown = 0x0207'u32
  wmMButtonUp = 0x0208'u32
  wmMouseWheel = 0x020a'u32
  wmDropFiles = 0x0233'u32
  wmDpiChanged = 0x02e0'u32
  pfdDrawToWindow = 4'u32
  pfdSupportOpenGl = 0x20'u32
  pfdDoubleBuffer = 1'u32
  swShow = 5'i32
  pmRemove = 1'u32
  idcArrow = cast[ptr uint16](32512)
  semFailCriticalErrors = 1'u32
  semNoGpFaultErrorBox = 2'u32
  semNoOpenFileErrorBox = 0x8000'u32

proc getModuleHandleW(name: ptr uint16): Handle {.importc: "GetModuleHandleW", stdcall.}
proc registerClassExW(wc: var WndClassExW): uint16 {.importc: "RegisterClassExW", stdcall.}
proc createWindowExW(exStyle: uint32, className, windowName: ptr uint16, style: uint32, x, y, w, h: int32, parent, menu, instance: Handle, param: pointer): Handle {.importc: "CreateWindowExW", stdcall.}
proc destroyWindow(hwnd: Handle): WinBool {.importc: "DestroyWindow", stdcall.}
proc defWindowProcW(hwnd: Handle, msg: uint32, wParam: uint, lParam: int): int {.importc: "DefWindowProcW", stdcall.}
proc peekMessageW(msg: var Msg, hwnd: Handle, low, high: uint32, remove: uint32): WinBool {.importc: "PeekMessageW", stdcall.}
proc translateMessage(msg: var Msg): WinBool {.importc: "TranslateMessage", stdcall.}
proc dispatchMessageW(msg: var Msg): int {.importc: "DispatchMessageW", stdcall.}
proc showWindow(hwnd: Handle, cmd: int32): WinBool {.importc: "ShowWindow", stdcall.}
proc adjustWindowRectEx(rect: var Rect, style: uint32, menu: WinBool, exStyle: uint32): WinBool {.importc: "AdjustWindowRectEx", stdcall.}
proc getClientRect(hwnd: Handle, rect: var Rect): WinBool {.importc: "GetClientRect", stdcall.}
proc clientToScreen(hwnd: Handle, point: var Point): WinBool {.importc: "ClientToScreen", stdcall.}
proc setWindowPos(hwnd, after: Handle, x, y, w, h: int32, flags: uint32): WinBool {.importc: "SetWindowPos", stdcall.}
proc setWindowTextW(hwnd: Handle, text: ptr uint16): WinBool {.importc: "SetWindowTextW", stdcall.}
proc getDC(hwnd: Handle): Handle {.importc: "GetDC", stdcall.}
proc releaseDC(hwnd, hdc: Handle): int32 {.importc: "ReleaseDC", stdcall.}
proc loadIconW(instance: Handle, name: ptr uint16): Handle {.importc: "LoadIconW", stdcall.}
proc loadCursorW(instance: Handle, name: ptr uint16): Handle {.importc: "LoadCursorW", stdcall.}
proc setCursor(cursor: Handle): Handle {.importc: "SetCursor", stdcall.}
proc clipCursor(rect: ptr Rect): WinBool {.importc: "ClipCursor", stdcall.}
proc registerRawInputDevices(devices: ptr RawInputDevice, count: uint32, size: uint32): WinBool {.importc: "RegisterRawInputDevices", stdcall.}
proc getRawInputData(input: Handle, command: uint32, data: pointer, size: var uint32, headerSize: uint32): uint32 {.importc: "GetRawInputData", stdcall.}
proc getDeviceCaps(hdc: Handle, index: int32): int32 {.importc: "GetDeviceCaps", stdcall.}
proc choosePixelFormat(hdc: Handle, pfd: var PixelFormatDescriptor): int32 {.importc: "ChoosePixelFormat", stdcall.}
proc setPixelFormat(hdc: Handle, format: int32, pfd: var PixelFormatDescriptor): WinBool {.importc: "SetPixelFormat", stdcall.}
proc describePixelFormat(hdc: Handle, format: int32, size: uint32, pfd: var PixelFormatDescriptor): int32 {.importc: "DescribePixelFormat", stdcall.}
proc gdiSwapBuffers(hdc: Handle): WinBool {.importc: "SwapBuffers", stdcall.}
proc wglCreateContext(hdc: Handle): Handle {.importc: "wglCreateContext", stdcall.}
proc wglDeleteContext(hglrc: Handle): WinBool {.importc: "wglDeleteContext", stdcall.}
proc wglMakeCurrent(hdc, hglrc: Handle): WinBool {.importc: "wglMakeCurrent", stdcall.}
proc wglGetProcAddress*(name: cstring): pointer {.importc: "wglGetProcAddress", stdcall.}
proc setErrorMode(mode: uint32): uint32 {.importc: "SetErrorMode", stdcall.}
proc openClipboard(owner: Handle): WinBool {.importc: "OpenClipboard", stdcall.}
proc closeClipboard(): WinBool {.importc: "CloseClipboard", stdcall.}
proc emptyClipboard(): WinBool {.importc: "EmptyClipboard", stdcall.}
proc setClipboardData(format: uint32, data: Handle): Handle {.importc: "SetClipboardData", stdcall.}
proc getClipboardData(format: uint32): Handle {.importc: "GetClipboardData", stdcall.}
proc globalAlloc(flags: uint32, bytes: uint): Handle {.importc: "GlobalAlloc", stdcall.}
proc globalLock(mem: Handle): pointer {.importc: "GlobalLock", stdcall.}
proc globalUnlock(mem: Handle): WinBool {.importc: "GlobalUnlock", stdcall.}
proc getKeyState(key: int32): int16 {.importc: "GetKeyState", stdcall.}
proc getWindowLongW(hwnd: Handle, index: int32): int32 {.importc: "GetWindowLongW", stdcall.}
proc setWindowLongW(hwnd: Handle, index: int32, value: int32): int32 {.importc: "SetWindowLongW", stdcall.}
proc getWindowRect(hwnd: Handle, rect: var Rect): WinBool {.importc: "GetWindowRect", stdcall.}
proc getWindowPlacement(hwnd: Handle, placement: var WindowPlacement): WinBool {.importc: "GetWindowPlacement", stdcall.}
proc setWindowPlacement(hwnd: Handle, placement: var WindowPlacement): WinBool {.importc: "SetWindowPlacement", stdcall.}
proc monitorFromWindow(hwnd: Handle, flags: uint32): Handle {.importc: "MonitorFromWindow", stdcall.}
proc getMonitorInfoW(monitor: Handle, info: pointer): WinBool {.importc: "GetMonitorInfoW", stdcall.}
proc postMessageW(hwnd: Handle, msg: uint32, wParam: uint, lParam: int): WinBool {.importc: "PostMessageW", stdcall.}
proc setCursorPos(x, y: int32): WinBool {.importc: "SetCursorPos", stdcall.}
proc getCursorPos(point: var Point): WinBool {.importc: "GetCursorPos", stdcall.}
proc setCapture(hwnd: Handle): Handle {.importc: "SetCapture", stdcall.}
proc releaseCapture(): WinBool {.importc: "ReleaseCapture", stdcall.}
proc trackMouseEvent(track: pointer): WinBool {.importc: "TrackMouseEvent", stdcall.}

var
  events: seq[WinEvent]
  current: ptr Window
  classRegistered: bool
  surrogate: uint16
  arrow: Handle

proc quietErrors*() =
  discard setErrorMode(semFailCriticalErrors or semNoGpFaultErrorBox or semNoOpenFileErrorBox)

proc dpiAware() =
  let user = getModuleHandleA("user32.dll")
  let context = cast[proc (value: int): WinBool {.stdcall.}](getProcAddress(user, "SetProcessDpiAwarenessContext"))
  if context != nil and context(-4) != 0:
    return
  let aware = cast[proc (): WinBool {.stdcall.}](getProcAddress(user, "SetProcessDPIAware"))
  if aware != nil:
    discard aware()

proc windowDpi(w: Window): int32 =
  let user = getModuleHandleA("user32.dll")
  let forWindow = cast[proc (hwnd: Handle): uint32 {.stdcall.}](getProcAddress(user, "GetDpiForWindow"))
  if forWindow != nil:
    let dpi = forWindow(w.hwnd)
    if dpi != 0:
      return int32(dpi)
  getDeviceCaps(w.hdc, 88)

proc push(e: WinEvent) {.raises: [].} =
  if current != nil:
    inc current.counts[e.kind]
  events.add e

proc clientPos(lParam: int): tuple[x, y: int32] =
  (int32(cast[int16](uint16(lParam and 0xffff))), int32(cast[int16](uint16((lParam shr 16) and 0xffff))))

proc utf8(code: uint32): string =
  if code < 0x80:
    result.add char(code)
  elif code < 0x800:
    result.add char(0xc0 or (code shr 6))
    result.add char(0x80 or (code and 0x3f))
  elif code < 0x10000:
    result.add char(0xe0 or (code shr 12))
    result.add char(0x80 or ((code shr 6) and 0x3f))
    result.add char(0x80 or (code and 0x3f))
  else:
    result.add char(0xf0 or (code shr 18))
    result.add char(0x80 or ((code shr 12) and 0x3f))
    result.add char(0x80 or ((code shr 6) and 0x3f))
    result.add char(0x80 or (code and 0x3f))

proc clientOnScreen(w: Window): Rect =
  var rect: Rect
  discard getClientRect(w.hwnd, rect)
  var a = Point(x: rect.left, y: rect.top)
  var b = Point(x: rect.right, y: rect.bottom)
  discard clientToScreen(w.hwnd, a)
  discard clientToScreen(w.hwnd, b)
  Rect(left: a.x, top: a.y, right: b.x, bottom: b.y)

proc applyGrab(w: var Window) =
  let hold = w.grabbed and w.focused and not w.minimized
  if hold and not w.holding:
    w.holdLast = Point(x: w.width div 2, y: w.height div 2)
  w.holding = hold
  if not w.visible:
    return
  if hold:
    var screen = clientOnScreen(w)
    discard clipCursor(addr screen)
    w.clipped = true
  elif w.clipped:
    discard clipCursor(nil)
    w.clipped = false

proc holdPointer*(w: var Window) =
  if not w.holding or not w.visible:
    return
  var screen = clientOnScreen(w)
  discard clipCursor(addr screen)
  w.clipped = true
  let middle = Point(x: (screen.left + screen.right) div 2, y: (screen.top + screen.bottom) div 2)
  var at: Point
  if getCursorPos(at) != 0 and (at.x != middle.x or at.y != middle.y):
    discard setCursorPos(middle.x, middle.y)
  w.holdLast = Point(x: middle.x - screen.left, y: middle.y - screen.top)

proc cancelPress(w: var Window) =
  surrogate = 0
  if w.buttons != 0:

    push WinEvent(kind: weMouseLeave)
    w.buttons = 0
    if w.visible:
      discard releaseCapture()

proc wndProc(hwnd: Handle, msg: uint32, wParam: uint, lParam: int): int {.stdcall.} =
  let w = current
  if w == nil or w.hwnd != hwnd:
    return defWindowProcW(hwnd, msg, wParam, lParam)
  case msg
  of importMessage:
    if w.visible:
      return receiveImports(lParam)
    return 0
  of wmDropFiles:
    receiveDrop(cast[Handle](wParam))
    return 0
  of wmClose:
    push WinEvent(kind: weClose)
    return 0
  of wmEraseBkgnd:
    return 1
  of wmGetMinMaxInfo:
    if not w.fullscreen and lParam != 0:

      var frame = Rect(right: 320, bottom: 210)
      let adjust = cast[proc (rect: var Rect, style: uint32, menu: WinBool, exStyle, dpi: uint32): WinBool
        {.stdcall.}](getProcAddress(getModuleHandleA("user32.dll"), "AdjustWindowRectExForDpi"))
      if adjust == nil or w.dpi <= 0 or adjust(frame, wsOverlappedWindow, 0, 0, uint32(w.dpi)) == 0:
        discard adjustWindowRectEx(frame, wsOverlappedWindow, 0, 0)
      let limits = cast[ptr MinMaxInfo](lParam)
      limits.minTrackSize.x = max(limits.minTrackSize.x, frame.right - frame.left)
      limits.minTrackSize.y = max(limits.minTrackSize.y, frame.bottom - frame.top)
      return 0
  of wmSize:
    let minimized = wParam == 1
    if minimized != w.minimized:
      w.minimized = minimized
      if minimized:
        cancelPress(w[])
      push WinEvent(kind: weMinimize, down: minimized)
    applyGrab(w[])
    return 0
  of wmMove:
    applyGrab(w[])
  of wmMouseLeave:

    w.tracking = false
    if not w.holding and w.buttons == 0:
      push WinEvent(kind: weMouseLeave)
    return 0
  of wmSetFocus, wmKillFocus:
    w.focused = msg == wmSetFocus
    if not w.focused:
      cancelPress(w[])
    applyGrab(w[])
    push WinEvent(kind: weFocus, down: w.focused)
    return 0
  of wmSetCursor:
    if (lParam and 0xffff) == 1:
      discard setCursor(if w.cursorHidden: nil else: arrow)
      return 1
  of wmKeyDown, wmSysKeyDown, wmKeyUp, wmSysKeyUp:
    let down = msg == wmKeyDown or msg == wmSysKeyDown
    push WinEvent(kind: weKey, code: int32(wParam and 0xff), down: down, repeat: down and ((lParam shr 30) and 1) != 0)

    if msg == wmSysKeyDown or msg == wmSysKeyUp:
      if wParam == 0x12 or wParam == 0x79:
        return 0
    else:
      return 0
  of wmSysCommand:
    if (wParam and 0xfff0) == 0xf100:
      return 0
  of wmChar:
    let unit = uint16(wParam and 0xffff)
    if unit >= 0xd800'u16 and unit < 0xdc00'u16:
      surrogate = unit
    else:
      var code = uint32(unit)
      if unit >= 0xdc00'u16 and unit < 0xe000'u16:
        if surrogate == 0:
          return 0
        code = 0x10000'u32 + ((uint32(surrogate) - 0xd800'u32) shl 10) + (uint32(unit) - 0xdc00'u32)
      surrogate = 0
      push WinEvent(kind: weChar, code: cast[int32](code), text: utf8(code))
    return 0
  of wmMouseMove:
    let pos = clientPos(lParam)
    if w.visible and not w.tracking:
      var track = TrackMouseEventData(size: uint32(sizeof(TrackMouseEventData)), flags: 2, hwnd: hwnd)
      w.tracking = trackMouseEvent(addr track) != 0
    if w.holding and not w.rawInput:

      let dx = pos.x - w.holdLast.x
      let dy = pos.y - w.holdLast.y
      w.holdLast = Point(x: pos.x, y: pos.y)
      if dx != 0 or dy != 0:
        push WinEvent(kind: weMouseRaw, x: dx, y: dy)
    push WinEvent(kind: weMouseMove, x: pos.x, y: pos.y)
    return 0
  of wmLButtonDown, wmLButtonUp, wmRButtonDown, wmRButtonUp, wmMButtonDown, wmMButtonUp:
    let pos = clientPos(lParam)
    let button = if msg <= wmLButtonUp: 1'i32 elif msg <= wmRButtonUp: 2'i32 else: 3'i32
    let down = msg == wmLButtonDown or msg == wmRButtonDown or msg == wmMButtonDown

    let before = w.buttons
    if down:
      w.buttons = w.buttons or (1'u32 shl button)
    else:
      w.buttons = w.buttons and not (1'u32 shl button)
    if w.visible:
      if before == 0 and w.buttons != 0:
        discard setCapture(hwnd)
      elif before != 0 and w.buttons == 0:
        discard releaseCapture()
    push WinEvent(kind: weMouseButton, code: button, down: down, x: pos.x, y: pos.y)
    return 0
  of wmMouseWheel:
    push WinEvent(kind: weMouseWheel, code: int32(cast[int16](uint16((wParam shr 16) and 0xffff))))
    return 0
  of wmInput:

    var buffer: array[96, uint8]
    var size = uint32(sizeof(buffer))
    let header = uint32(8 + 2 * sizeof(pointer))
    if getRawInputData(cast[Handle](lParam), 0x10000003'u32, addr buffer[0], size, header) != 0xffffffff'u32:
      if cast[ptr uint32](addr buffer[0])[] == 0 and (cast[ptr uint16](addr buffer[header])[] and 1) == 0:
        let dx = cast[ptr int32](addr buffer[header + 12])[]
        let dy = cast[ptr int32](addr buffer[header + 16])[]
        if dx != 0 or dy != 0:
          push WinEvent(kind: weMouseRaw, x: dx, y: dy)
  of wmDpiChanged:
    w.dpi = int32(wParam and 0xffff)
    let suggested = cast[ptr Rect](lParam)
    if suggested != nil:
      discard setWindowPos(hwnd, nil, suggested.left, suggested.top, suggested.right - suggested.left, suggested.bottom - suggested.top, 0x14)
    return 0
  else:
    discard
  defWindowProcW(hwnd, msg, wParam, lParam)

proc hasExtension(list: cstring, name: string): bool =
  if list == nil:
    return false
  let text = $list
  var start = 0
  while start < text.len:
    var stop = start
    while stop < text.len and text[stop] != ' ':
      inc stop
    if text.substr(start, stop - 1) == name:
      return true
    start = stop + 1

proc createGlContext(w: var Window, config: WindowConfig): string =
  var pfd = PixelFormatDescriptor(size: uint16(sizeof(PixelFormatDescriptor)), version: 1,
    flags: pfdDrawToWindow or pfdSupportOpenGl or pfdDoubleBuffer, pixelType: 0, colorBits: 32, alphaBits: 8,
    depthBits: 24, stencilBits: 8)
  let format = choosePixelFormat(w.hdc, pfd)
  if format == 0:
    return "no pixel format with opengl"
  discard describePixelFormat(w.hdc, format, uint32(sizeof(pfd)), pfd)
  if setPixelFormat(w.hdc, format, pfd) == 0:
    return "the pixel format is not set"
  let base = wglCreateContext(w.hdc)
  if base == nil:
    return "wglCreateContext failed"
  if wglMakeCurrent(w.hdc, base) == 0:
    return "wglMakeCurrent failed"
  w.hglrc = base
  w.profile = gpCompat
  let extensionsString = cast[proc (hdc: Handle): cstring {.stdcall.}](wglGetProcAddress("wglGetExtensionsStringARB"))
  let wglExtensions = if extensionsString != nil: extensionsString(w.hdc) else: nil
  if config.profile == gpEs:

    let createAttribs = cast[proc (hdc, share: Handle, attribs: ptr int32): Handle {.stdcall.}](wglGetProcAddress("wglCreateContextAttribsARB"))
    if createAttribs != nil and (hasExtension(wglExtensions, "WGL_EXT_create_context_es2_profile") or
        hasExtension(wglExtensions, "WGL_EXT_create_context_es_profile")):
      var attribs = [0x2091'i32, max(config.esMajor, 2), 0x2092, 0, 0x9126, 4, 0]
      let es = createAttribs(w.hdc, nil, addr attribs[0])
      if es != nil:
        discard wglMakeCurrent(nil, nil)
        discard wglDeleteContext(base)
        if wglMakeCurrent(w.hdc, es) == 0:
          return "wglMakeCurrent of the es context failed"
        w.hglrc = es
        w.profile = gpEs
  if hasExtension(wglExtensions, "WGL_EXT_swap_control"):
    w.swapControl = wglGetProcAddress("wglSwapIntervalEXT")
  ""

proc refreshClientSize*(w: var Window) =
  if w.minimized:
    return
  var rect: Rect
  if getClientRect(w.hwnd, rect) != 0 and rect.right > 0 and rect.bottom > 0:
    w.width = rect.right
    w.height = rect.bottom

proc createWindow*(w: var Window, config: WindowConfig): string =
  quietErrors()
  dpiAware()
  let instance = getModuleHandleW(nil)
  let className = widen(gameWindowClass)
  if arrow == nil:
    arrow = loadCursorW(nil, idcArrow)
  if not classRegistered:
    let icon = loadIconW(instance, cast[ptr uint16](1))
    var wc = WndClassExW(size: uint32(sizeof(WndClassExW)), style: csOwnDc, wndProc: cast[pointer](wndProc),
      instance: instance, icon: icon, iconSm: icon, cursor: arrow, className: className.p)
    if registerClassExW(wc) == 0:
      return "the window class is not registered"
    classRegistered = true
  var rect = Rect(left: 0, top: 0, right: config.width, bottom: config.height)
  discard adjustWindowRectEx(rect, wsOverlappedWindow, 0, 0)
  let title = widen(config.title)
  current = addr w
  w.width = config.width
  w.height = config.height
  w.visible = config.visible
  w.hwnd = createWindowExW(0, className.p, title.p, wsOverlappedWindow, cwUseDefault, cwUseDefault,
    rect.right - rect.left, rect.bottom - rect.top, nil, nil, instance, nil)
  if w.hwnd == nil:
    return "the window is not created"
  w.hdc = getDC(w.hwnd)
  w.dpi = windowDpi(w)
  result = createGlContext(w, config)
  if result.len != 0:
    return
  w.refreshClientSize()
  events.setLen(0)
  if config.visible:
    listenForImports(w.hwnd)
    acceptDrops(w.hwnd, 1)
    var device = RawInputDevice(usagePage: 1, usage: 2, flags: 0, target: w.hwnd)
    w.rawInput = registerRawInputDevices(addr device, 1, uint32(sizeof(RawInputDevice))) != 0
    discard showWindow(w.hwnd, swShow)

proc destroyWindow*(w: var Window) =
  if w.visible and w.hwnd != nil:
    stopImports(w.hwnd)
  discard clipCursor(nil)
  if w.hglrc != nil:
    discard wglMakeCurrent(nil, nil)
    discard wglDeleteContext(w.hglrc)
    w.hglrc = nil
  if w.hwnd != nil:
    if w.hdc != nil:
      discard releaseDC(w.hwnd, w.hdc)
    discard destroyWindow(w.hwnd)
    w.hwnd = nil
  current = nil

proc pumpMessages*(w: var Window): seq[WinEvent] =
  var msg: Msg
  while peekMessageW(msg, nil, 0, 0, pmRemove) != 0:
    discard translateMessage(msg)
    discard dispatchMessageW(msg)
  result = move(events)
  events = @[]

proc swapBuffers*(w: Window): bool {.raises: [].} =
  gdiSwapBuffers(w.hdc) != 0

proc setSwapInterval*(w: Window, interval: int32): bool {.raises: [].} =
  if w.swapControl == nil:
    return false
  cast[proc (interval: int32): WinBool {.stdcall, raises: [], gcsafe.}](w.swapControl)(interval) != 0

proc setTitle*(w: Window, title: string) =
  let wide = widen(title)
  discard setWindowTextW(w.hwnd, wide.p)

proc setClientSize*(w: var Window, width, height: int32) =
  var rect = Rect(left: 0, top: 0, right: width, bottom: height)
  discard adjustWindowRectEx(rect, wsOverlappedWindow, 0, 0)
  discard setWindowPos(w.hwnd, nil, 0, 0, rect.right - rect.left, rect.bottom - rect.top, 0x16)

type
  MonitorInfo = object
    size: uint32
    monitor: Rect
    work: Rect
    flags: uint32
  WindowPlace* = tuple[x, y, width, height: int32]

const
  gwlStyle = -16'i32
  wsPopup = 0x80000000'u32
  wsVisible = 0x10000000'u32

proc monitorPlace*(w: Window): WindowPlace =
  var info = MonitorInfo(size: uint32(sizeof(MonitorInfo)))
  if getMonitorInfoW(monitorFromWindow(w.hwnd, 2), addr info) != 0:
    result = (info.monitor.left, info.monitor.top, info.monitor.right - info.monitor.left, info.monitor.bottom - info.monitor.top)

proc windowPlace*(w: Window): WindowPlace =
  var rect: Rect
  if getWindowRect(w.hwnd, rect) != 0:
    result = (rect.left, rect.top, rect.right - rect.left, rect.bottom - rect.top)

proc windowStyle*(w: Window): uint32 =
  cast[uint32](getWindowLongW(w.hwnd, gwlStyle))

proc windowHasFrame*(w: Window): bool =
  (windowStyle(w) and 0x00c00000'u32) == 0x00c00000'u32 and (windowStyle(w) and wsPopup) == 0

proc setFullscreen*(w: var Window, on: bool) =
  if w.hwnd == nil or on == w.fullscreen:
    return
  let shown = windowStyle(w) and wsVisible
  if on:
    discard getWindowRect(w.hwnd, w.restore)
    w.maximized = WindowPlacement(length: uint32(sizeof(WindowPlacement)))
    if not w.visible or getWindowPlacement(w.hwnd, w.maximized) == 0:
      w.maximized.showCmd = 0
    let place = monitorPlace(w)
    if place.width <= 0 or place.height <= 0:
      return
    w.fullscreen = true
    discard setWindowLongW(w.hwnd, gwlStyle, cast[int32](wsPopup or shown))
    discard setWindowPos(w.hwnd, nil, place.x, place.y, place.width, place.height, 0x34)
  else:
    w.fullscreen = false
    discard setWindowLongW(w.hwnd, gwlStyle, cast[int32](wsOverlappedWindow or shown))
    if w.maximized.showCmd == 3:
      discard setWindowPos(w.hwnd, nil, 0, 0, 0, 0, 0x37)
      if setWindowPlacement(w.hwnd, w.maximized) != 0:
        return
    discard setWindowPos(w.hwnd, nil, w.restore.left, w.restore.top, w.restore.right - w.restore.left,
      w.restore.bottom - w.restore.top, 0x34)

proc setCursorHidden*(w: var Window, hidden: bool) =
  w.cursorHidden = hidden
  w.grabbed = hidden
  applyGrab(w)
  if w.visible and w.focused:
    discard setCursor(if hidden: nil else: arrow)

proc packPos(x, y: int32): int =
  int((uint32(cast[uint16](int16(y))) shl 16) or uint32(cast[uint16](int16(x))))

proc postMouseMove*(w: Window, x, y: int32) =
  discard postMessageW(w.hwnd, wmMouseMove, 0, packPos(x, y))

proc postMouseButton*(w: Window, button: int32, down: bool, x, y: int32) =
  let msg = case button
    of 2: (if down: wmRButtonDown else: wmRButtonUp)
    of 3: (if down: wmMButtonDown else: wmMButtonUp)
    else: (if down: wmLButtonDown else: wmLButtonUp)
  discard postMessageW(w.hwnd, msg, 0, packPos(x, y))

proc postMouseWheel*(w: Window, delta: int32, x, y: int32) =
  discard postMessageW(w.hwnd, wmMouseWheel, uint(cast[uint16](int16(delta))) shl 16, packPos(x, y))

proc postMouseLeave*(w: Window) =
  discard postMessageW(w.hwnd, wmMouseLeave, 0, 0)

proc postKey*(w: Window, key: int32, down: bool) =
  let flags = if down: 1 else: cast[int](0xc0000001'u)
  discard postMessageW(w.hwnd, (if down: wmKeyDown else: wmKeyUp), uint(key), flags)

proc postText*(w: Window, text: string) =
  let units = widen(text)
  for i in 0 ..< units.data.len - 1:
    discard postMessageW(w.hwnd, wmChar, uint(units.data[i]), 1)

proc postFocus*(w: Window, gained: bool) =
  discard postMessageW(w.hwnd, (if gained: wmSetFocus else: wmKillFocus), 0, 0)

proc postMinimize*(w: Window, minimized: bool) =
  discard postMessageW(w.hwnd, wmSize, (if minimized: 1 else: 0), (if minimized: 0 else: packPos(w.width, w.height)))

proc keyIsDown*(key: int32): bool =
  getKeyState(key) < 0

proc setClipboardText*(w: Window, text: string): bool =
  if openClipboard(w.hwnd) == 0:
    return false
  discard emptyClipboard()
  let wide = widen(text)
  let bytes = wide.data.len * 2
  let mem = globalAlloc(2, uint(bytes))
  if mem != nil:
    let target = globalLock(mem)
    copyMem(target, unsafeAddr wide.data[0], bytes)
    discard globalUnlock(mem)
    result = setClipboardData(13, mem) != nil
  discard closeClipboard()

proc getClipboardText*(w: Window): string =
  if openClipboard(w.hwnd) == 0:
    return ""
  let mem = getClipboardData(13)
  if mem != nil:
    let source = cast[ptr uint16](globalLock(mem))
    if source != nil:
      result = narrowZ(source)
      discard globalUnlock(mem)
  discard closeClipboard()
