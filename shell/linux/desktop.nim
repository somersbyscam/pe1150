import std/[os, osproc, strutils]
import api, ui/core/uicoretypes
from ui/components/texteditcomponent import editTextAt
import ../posix/[client, platform, files, clock]

{.compile: "window.c".}
{.passL: "-lSDL2".}

type
  DesktopClient* = ref object of AppPlatformPosix
    textCaret, pointerX, pointerY, fullscreen: int32
    hidden, picker: bool
    requests: seq[tuple[settings: FilePickerSettings, image: ImagePickingCallback]]
  GameEvent = object
    kind, code, down, repeated, x, y: int32
    text: array[4096, char]

proc gameOpen(driver, title, icon: cstring): cstring {.importc, cdecl.}
proc gameDriver(): cstring {.importc, cdecl.}
proc gameRenderer(): cstring {.importc, cdecl.}
proc gameClose*() {.importc, cdecl.}
proc gameSize(w, h, dpi: var int32) {.importc, cdecl.}
proc gamePresent() {.importc, cdecl.}
proc gamePoll(event: var GameEvent): cint {.importc, cdecl.}
proc gameText(enabled: cint) {.importc, cdecl.}
proc gameCapture(enabled: cint) {.importc, cdecl.}
proc gameFullscreen(enabled: cint) {.importc, cdecl.}
proc gameTitle(title: cstring) {.importc, cdecl.}
proc gameResize(w, h: cint) {.importc, cdecl.}
proc gameInbox*(path: cstring): cint {.importc, cdecl.}
proc gameSend*(path: cstring): cint {.importc, cdecl.}
proc getClipboard(): cstring {.importc: "SDL_GetClipboardText", cdecl.}
proc freeClipboard(p: cstring) {.importc: "SDL_free", cdecl.}
proc setText(text: cstring): cint {.importc: "SDL_SetClipboardText", cdecl.}

method getPlatformType*(self: DesktopClient): int32 = 0
method getBuildPlatform*(self: DesktopClient): int32 = 7
method getPlatformUIScalingRules*(self: DesktopClient): UIScalingRules = UIScalingRules.Desktop
method getEdition*(self: DesktopClient): string = "win10"
method useXboxControlHelpers*(self: DesktopClient): bool = true
method hasHardwareBackButton*(self: DesktopClient): bool = false
method isTablet*(self: DesktopClient): bool = false
method supportsClipboard*(self: DesktopClient): bool = true
method supportsFilePicking*(self: DesktopClient): bool = self.picker
method setClipboard*(self: DesktopClient, text: string) = discard setText(text.cstring)
method setWindowText*(self: DesktopClient, title: string) = gameTitle(title.cstring)
method setWindowSize*(self: DesktopClient, w, h: int32) = gameResize(w, h)

method setFullscreenMode*(self: DesktopClient, mode: FullscreenMode) =
  self.fullscreen = int32(int32(mode) == 1)

method hideMousePointer*(self: DesktopClient) =
  self.hidden = true
  gameCapture(1)

method showMousePointer*(self: DesktopClient) =
  self.hidden = false
  gameCapture(0)

method showKeyboard*(self: DesktopClient, text: string, maxLength: int32, limitInput, numbersOnly, multiline: bool, pos: Vec2) =
  AppPlatform_showKeyboard(self, text, maxLength, limitInput, numbersOnly, multiline, pos)
  self.textCaret = Util.utf8len(text, true)
  Keyboard.inputCaretLocation.add self.textCaret
  gameText(1)

method updateTextBoxText*(self: DesktopClient, text: string) =
  self.textCaret = Util.utf8len(text, true)
  Keyboard.inputCaretLocation.add self.textCaret

method hideKeyboard*(self: DesktopClient) =
  AppPlatform_hideKeyboard(self)
  gameText(0)

method pickFile*(self: DesktopClient, settings: var FilePickerSettings) =
  self.requests.add (settings, ImagePickingCallback(nil))

method pickImage*(self: DesktopClient, callback: ImagePickingCallback) =
  var settings = initFilePickerSettings()
  settings.setPickerTitle(I18n.get("skins.picker.custom.button"))
  settings.addFileDescription("png", "PNG", true)
  self.requests.add (settings, callback)

proc choose(self: DesktopClient, settings: FilePickerSettings, image: ImagePickingCallback) =
  let save = int32(settings.getPickerType()) == 2
  var args = @["--file-selection", "--title=" & settings.getPickerTitle()]
  if save:
    args.add "--save"
    args.add "--filename=" & settings.getDefaultFileName()
  for kind in settings.getFileDescriptions():
    args.add "--file-filter=" & kind.description & " | *." & kind.extension
  let path = if self.picker: execProcess("zenity", args = args, options = {poUsePath}).strip() else: ""
  if path.len == 0 or not path.isAbsolute:
    if image != nil: image.onImagePickingCanceled()
    return
  let inside = "/picked/" & extractFilename(path)
  let staged = toNative(inside)
  createDir(parentDir(staged))
  if not save: copyFile(path, staged)
  if image != nil:
    defer: removeFile(staged)
    image.onImagePickingSuccess(inside)
    return
  var answer = settings
  if save:
    let done = settings.onOperationComplete
    answer.onOperationComplete = proc (success: bool) {.closure, raises: [].} =
      var ok = success
      try:
        if ok: copyFile(staged, path)
        removeFile(staged)
      except CatchableError as e:
        shellLog(e.msg)
        ok = false
      if done != nil: done(ok)
  if settings.onFilePicked != nil: settings.onFilePicked(answer, inside)

proc clipboardText(self: DesktopClient): string =
  let value = getClipboard()
  if value != nil:
    result = $value
    freeClipboard(value)

proc feedText(text: string) =
  Keyboard.feedText(text, false, 0)

include ../desktop/textinput

proc coord(value: int32): int16 = int16(clamp(value, -32768, 32767))

proc button(self: DesktopClient, code: int32, down: bool) =
  if code in 1 .. 3:
    Mouse.feed(char(code), char(down), coord(self.pointerX), coord(self.pointerY), 0, 0)

proc key(self: DesktopClient, code: int32, down, repeated, ctrl: bool) =
  if code notin 1 .. 255: return
  if code == 122:
    if down and not repeated:
      let options = self.game.getOptions()
      options.setFullscreen(not options.getFullscreen())
      Options.save()
    return
  if self.editKey(code, down): return
  if not repeated:
    Keyboard.inputs.add KeyboardInput(state: int32(down), key: uint8(code))
    Keyboard.states[code] = int32(down)
  if down and self.keyboardVisible:
    if ctrl and code == 86: self.typeText(22, "")
    elif code == 8: self.typeText(8, "\b")
    elif code == 13: self.typeText(13, "\n")

proc openDesktop*(driver, title, icon, locale: string): DesktopClient =
  let error = gameOpen(driver.cstring, title.cstring, icon.cstring)
  if error != nil: raise newException(IOError, $error)
  var w, h, dpi: int32
  gameSize(w, h, dpi)
  shellLog("video " & $gameDriver() & " " & $gameRenderer() & " " & $w & "x" & $h)
  result = DesktopClient(fullscreen: -1, picker: findExe("zenity").len > 0)
  clientStart(locale, title, w, h, dpi, result)
  if result.game.getOptions().getFullscreen(): result.fullscreen = 1

proc tick*(self: DesktopClient, pending: var seq[string]): bool =
  var e: GameEvent
  while gamePoll(e) != 0:
    let down = e.down != 0
    case e.kind
    of 1: self.key(e.code, down, e.repeated != 0, e.x != 0)
    of 2: self.typeText(32, $cast[cstring](addr e.text[0]))
    of 3:
      if not self.hidden:
        self.pointerX = e.x
        self.pointerY = e.y
        Mouse.feed('\0', '\0', coord(e.x), coord(e.y), 0, 0)
    of 4:
      if self.hidden: Mouse.feedRelative('\0', '\0', coord(e.x), coord(e.y))
    of 5:
      self.pointerX = e.x
      self.pointerY = e.y
      self.button(e.code, down)
    of 6:
      Mouse.feed('\4', cast[char](int8(clamp(e.code, -127, 127))), coord(self.pointerX), coord(self.pointerY), 0, 0)
    of 7:
      if not down:
        for code in 1'i32 .. 3'i32:
          if Mouse.isButtonDown(code): self.button(code, false)
      clientFocus(down)
    of 8:
      if down: clientPause()
      else: clientResume()
    of 9: self.game.quit()
    of 10: pending.add $cast[cstring](addr e.text[0])
    of 11:
      if not self.hidden: Mouse.instance.inputs.add MouseAction(x: -1, y: -1)
    of 12: feedTouch(e.code, e.down, e.x, e.y)
    of 13: feedGamepadDevice(e.code, down, false)
    of 14: feedGamepadButton(e.x, e.code, down)
    of 15: feedGamepadAxis(e.x, e.code, e.y)
    else: discard
  if self.destroyRequested: return false
  if self.paused:
    sleep(20)
    return true
  if self.fullscreen >= 0:
    gameFullscreen(self.fullscreen)
    self.fullscreen = -1
  var w, h, dpi: int32
  gameSize(w, h, dpi)
  if w != self.engine.width or h != self.engine.height or dpi != self.densityDpi:
    clientResize(w, h, dpi)
    shellLog("window " & $w & "x" & $h & " gui scale " & $GuiData.getGuiScale())
  if self.requests.len != 0:
    let request = self.requests[0]
    self.requests.delete(0)
    try: self.choose(request.settings, request.image)
    except CatchableError as error:
      if request.image != nil: request.image.onImagePickingCanceled()
      shellLog(error.msg)
  if not clientFrame(): return false
  if pending.len > 0 and acceptImport(pending[0], extractFilename(pending[0])):
    pending.delete(0)
  gamePresent()
  true
