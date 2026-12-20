import ../gamepad

type
  XInputGamepad {.pure.} = object
    buttons: uint16
    leftTrigger, rightTrigger: uint8
    thumbLx, thumbLy, thumbRx, thumbRy: int16
  XInputState {.pure.} = object
    packetNumber: uint32
    gamepad: XInputGamepad
  XInputGetStateProc = proc(userIndex: uint32, state: ptr XInputState): uint32 {.stdcall.}

proc loadLibraryA(name: cstring): pointer {.importc: "LoadLibraryA", stdcall, dynlib: "kernel32.dll".}
proc getProcAddress(module: pointer, name: cstring): pointer {.importc: "GetProcAddress", stdcall, dynlib: "kernel32.dll".}

var
  xinputLoaded: bool
  xinputGetState: XInputGetStateProc
  connected: array[4, bool]

const buttonMap: array[14, tuple[mask: uint16, id: int32]] = [
  (0x1000'u16, 0'i32), (0x2000'u16, 1'i32), (0x4000'u16, 2'i32), (0x8000'u16, 3'i32),
  (0x0001'u16, 4'i32), (0x0002'u16, 5'i32), (0x0004'u16, 6'i32), (0x0008'u16, 7'i32),
  (0x0040'u16, 8'i32), (0x0080'u16, 9'i32), (0x0100'u16, 10'i32), (0x0200'u16, 11'i32),
  (0x0020'u16, 12'i32), (0x0010'u16, 13'i32),
]

proc ensureXInput() =
  if xinputLoaded: return
  xinputLoaded = true
  for dll in ["xinput1_4.dll", "xinput1_3.dll", "xinput9_1_0.dll"]:
    let module = loadLibraryA(dll)
    if module != nil:
      let sym = getProcAddress(module, "XInputGetState")
      if sym != nil:
        xinputGetState = cast[XInputGetStateProc](sym)
        return

proc pollWinGamepads*() =
  ensureXInput()
  if xinputGetState == nil: return
  for slot in 0'u32 .. 3'u32:
    let devId = int32(slot) + 1
    var state: XInputState
    if xinputGetState(slot, addr state) == 0'u32:
      if not connected[slot]:
        connected[slot] = true
        gamepadConnect(devId, true)
      let gp = state.gamepad
      for entry in buttonMap:
        gamepadButton(devId, entry.id, (gp.buttons and entry.mask) != 0)
      # xinput +y is up, gamepad helpers expect +y down
      let lx = clamp(float32(gp.thumbLx) / 32767'f32, -1'f32, 1'f32)
      let ly = clamp(-float32(gp.thumbLy) / 32767'f32, -1'f32, 1'f32)
      let rx = clamp(float32(gp.thumbRx) / 32767'f32, -1'f32, 1'f32)
      let ry = clamp(-float32(gp.thumbRy) / 32767'f32, -1'f32, 1'f32)
      gamepadLeftStick(devId, lx, ly)
      gamepadRightStick(devId, rx, ry)
      gamepadTrigger(devId, 0, float32(gp.leftTrigger) / 255'f32)
      gamepadTrigger(devId, 1, float32(gp.rightTrigger) / 255'f32)
    elif connected[slot]:
      connected[slot] = false
      gamepadConnect(devId, false)

proc releaseWinGamepads*() =
  gamepadReleaseAll()
