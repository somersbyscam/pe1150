import system/ansi_c
import mixer, vendorpath

const vendor = vendorDir("miniaudio")
{.passC: "-I\"" & vendor & "\"".}
{.compile: "sounddevice.c".}
when defined(android):
  {.passL: "-lm -ldl -llog".}
elif defined(linux):
  {.passL: "-lpthread -lm -ldl".}

type
  Device = distinct pointer
  RenderProc = proc (user: pointer, frames: ptr UncheckedArray[float32], count: cuint) {.cdecl, gcsafe, raises: [].}

proc nb_sound_open(silent: cint, rate: cuint, render: RenderProc, user: pointer): Device {.importc, cdecl, raises: [].}
proc nb_sound_backend(device: Device): cstring {.importc, cdecl, raises: [].}
proc nb_sound_pause(device: Device, paused: cint) {.importc, cdecl, raises: [].}
proc nb_sound_close(device: Device) {.importc, cdecl, raises: [].}
proc nb_sound_clock(): culonglong {.importc, cdecl, gcsafe, raises: [].}

var
  device: Device
  ring: ptr UncheckedArray[float32]
  ringFrames: int
  written: uint64

proc soundClockNs*(): uint64 {.nimcall, gcsafe, stackTrace: off, raises: [].} =
  uint64(nb_sound_clock())

proc render(user: pointer, frames: ptr UncheckedArray[float32], count: cuint) {.cdecl, gcsafe, stackTrace: off, raises: [].} =
  mixerRender(cast[ptr Mixer](user), frames, int(count))
  {.cast(gcsafe).}:
    if ring != nil:
      var at = int(written mod uint64(ringFrames))
      var done = 0
      while done < int(count):
        let run = min(int(count) - done, ringFrames - at)
        copyMem(addr ring[at * 2], addr frames[done * 2], run * 2 * sizeof(float32))
        done += run
        at = (at + run) mod ringFrames
      written += uint64(count)

proc soundCaptureStart*(seconds: int, rate: int) =
  if ring == nil and seconds > 0:
    ringFrames = seconds * rate

    ring = cast[ptr UncheckedArray[float32]](c_calloc(csize_t(ringFrames), csize_t(2 * sizeof(float32))))

proc soundCaptureFrames*(): uint64 =
  written

proc soundCaptureRead*(first: uint64, frames: int, dst: var seq[float32]): int =
  if ring == nil:
    return 0
  let total = written
  var start = first
  if total > uint64(ringFrames) and start < total - uint64(ringFrames):
    start = total - uint64(ringFrames)
  if start >= total:
    return 0
  let count = int(min(uint64(frames), total - start))
  let at = dst.len
  dst.setLen(at + count * 2)
  for i in 0 ..< count:
    let slot = int((start + uint64(i)) mod uint64(ringFrames))
    dst[at + i * 2] = ring[slot * 2]
    dst[at + i * 2 + 1] = ring[slot * 2 + 1]
  count

proc soundDeviceOpen*(m: ptr Mixer, silent: bool): bool =
  if pointer(device) != nil:
    return true
  discard nb_sound_clock()
  m.clockProc = soundClockNs
  device = nb_sound_open(cint(ord(silent)), cuint(mixerRate(m)), render, m)
  pointer(device) != nil

proc soundDeviceBackend*(): string =
  if pointer(device) == nil: "none" else: $nb_sound_backend(device)

proc soundDevicePause*(paused: bool) =
  if pointer(device) != nil:
    nb_sound_pause(device, cint(ord(paused)))

proc soundDeviceClose*() =
  if pointer(device) != nil:
    nb_sound_close(device)
    device = Device(nil)
