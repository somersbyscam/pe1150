import api, allimpl
import ../shell/posix/[hooks, client, files]

{.compile: "../shell/android/bridge.c".}

proc start(root, external, data, region, packageName, model: cstring, width, height, dpi: int32) {.exportc: "synStart", cdecl.} =
  externalRoot = $external
  installHooks($root, $data)
  clientStart($region, $packageName, width, height, dpi, deviceModel = $model)

proc frame(): cint {.exportc: "synFrame", cdecl.} =
  if not clientFrame(): return 0
  if multiplayerNetwork() != nil: return 2
  1

proc networkTick(): cint {.exportc: "synNetworkTick", cdecl.} =
  let network = multiplayerNetwork()
  if network == nil: return 0
  network.runEvents()
  if multiplayerNetwork() != network: return 0
  network.update()
  cint(multiplayerNetwork() == network)

proc resize(w, h, dpi: int32) {.exportc: "synResize", cdecl.} = clientResize(w, h, dpi)
proc lost() {.exportc: "synLost", cdecl.} = clientContextLost()
proc pauseGame() {.exportc: "synPause", cdecl.} = clientPause()
proc resumeGame() {.exportc: "synResume", cdecl.} = clientResume()
proc focus(value: cint) {.exportc: "synFocus", cdecl.} = clientFocus(value != 0)
proc trim() {.exportc: "synTrim", cdecl.} = clientLowMemory()
proc stop() {.exportc: "synStop", cdecl.} = clientStop()
proc touch(id, action, x, y: int32) {.exportc: "synTouch", cdecl.} = feedTouch(id, action, x, y)
proc key(code, down: int32) {.exportc: "synKey", cdecl.} = feedKey(code, down != 0)
proc edit(text: cstring, caret: int32) {.exportc: "synEdit", cdecl.} =
  if text != nil:
    feedText($text)
  feedCaret(caret)
