import api
import winbase, winthread

type
  CTm = object
    sec, min, hour, mday, mon, year, wday, yday, isdst: int32

proc cLocaltime64(tm: var CTm, time: ptr int64): int32 {.importc: "_localtime64_s", cdecl.}
proc cGmtime64(tm: var CTm, time: ptr int64): int32 {.importc: "_gmtime64_s", cdecl.}
proc cMktime64(tm: var CTm): int64 {.importc: "_mktime64", cdecl.}
proc cMkgmtime64(tm: var CTm): int64 {.importc: "_mkgmtime64", cdecl.}
proc cExit(code: int32) {.importc: "_exit", cdecl.}

type
  PreciseTimeProc = proc (time: var FileTime) {.stdcall, raises: [].}

var
  preciseTime: PreciseTimeProc
  counterFrequency: int64
  counterStart: int64
  clockOffsetNs: int64
  nbShellAbort*: proc () {.nimcall, raises: [].}
  nbShellLog*: proc (source: string, text: string) {.nimcall, raises: [].}

proc epochNs(): int64 {.nimcall, raises: [], stackTrace: off.} =
  var now: FileTime
  if preciseTime != nil:
    preciseTime(now)
  else:
    getSystemTimeAsFileTime(now)
  fileTimeToUnixNs(now) + clockOffsetNs

proc steadyNs(): int64 {.nimcall, raises: [], stackTrace: off.} =
  var count: int64
  discard queryPerformanceCounter(count)
  let ticks = count - counterStart
  (ticks div counterFrequency) * 1000000000 + (ticks mod counterFrequency) * 1000000000 div counterFrequency + clockOffsetNs

proc shellSteadyNs*(): int64 {.raises: [].} =
  steadyNs() - clockOffsetNs

proc shellWarpClock*(ns: int64) {.raises: [].} =
  clockOffsetNs += ns

proc fromCTm(tm: CTm, offset: int32, into: var LibcTm) =
  into.sec = tm.sec
  into.min = tm.min
  into.hour = tm.hour
  into.mday = tm.mday
  into.mon = tm.mon
  into.year = tm.year
  into.wday = tm.wday
  into.yday = tm.yday
  into.isdst = tm.isdst
  into.gmtoff = offset
  into.zone = nil

proc toCTm(tm: LibcTm): CTm =
  CTm(sec: tm.sec, min: tm.min, hour: tm.hour, mday: tm.mday, mon: tm.mon, year: tm.year, wday: tm.wday,
    yday: tm.yday, isdst: tm.isdst)

proc hookLocaltime(time: int32, tm: var LibcTm): bool {.nimcall, raises: [].} =
  var t = int64(time)
  var local: CTm
  if cLocaltime64(local, addr t) != 0:
    return false

  var copy = local
  let offset = int32(cMkgmtime64(copy) - t)
  fromCTm(local, offset, tm)
  true

proc hookGmtime(time: int32, tm: var LibcTm): bool {.nimcall, raises: [].} =
  var t = int64(time)
  var utc: CTm
  if cGmtime64(utc, addr t) != 0:
    return false
  fromCTm(utc, 0, tm)
  true

proc hookMktime(tm: var LibcTm): int32 {.nimcall, raises: [].} =
  var c = toCTm(tm)
  let t = cMktime64(c)
  if t < 0:
    return -1

  fromCTm(c, tm.gmtoff, tm)
  int32(t)

const
  dayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
  monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
    "November", "December"]

proc two(v: int32, pad: char = '0'): string =
  result = $(v mod 100)
  if result.len < 2:
    result = pad & result

proc formatTime(format: string, tm: LibcTm): string {.raises: [].} =
  var i = 0
  while i < format.len:
    let c = format[i]
    inc i
    if c != '%' or i >= format.len:
      result.add c
      continue
    let conversion = format[i]
    inc i
    let wday = int(tm.wday) mod 7
    let mon = int(tm.mon) mod 12
    case conversion
    of 'a': result.add dayNames[(wday + 7) mod 7][0 .. 2]
    of 'A': result.add dayNames[(wday + 7) mod 7]
    of 'b', 'h': result.add monthNames[(mon + 12) mod 12][0 .. 2]
    of 'B': result.add monthNames[(mon + 12) mod 12]
    of 'c': result.add formatTime("%a %b %e %H:%M:%S %Y", tm)
    of 'C': result.add two((tm.year + 1900) div 100)
    of 'd': result.add two(tm.mday)
    of 'D': result.add formatTime("%m/%d/%y", tm)
    of 'e': result.add two(tm.mday, ' ')
    of 'F': result.add formatTime("%Y-%m-%d", tm)
    of 'H': result.add two(tm.hour)
    of 'I': result.add two(if tm.hour mod 12 == 0: 12'i32 else: tm.hour mod 12)
    of 'j':
      let day = $(tm.yday + 1)
      result.add (if day.len == 1: "00" elif day.len == 2: "0" else: "") & day
    of 'm': result.add two(tm.mon + 1)
    of 'M': result.add two(tm.min)
    of 'n': result.add '\n'
    of 'p': result.add (if tm.hour < 12: "AM" else: "PM")
    of 'R': result.add formatTime("%H:%M", tm)
    of 'S': result.add two(tm.sec)
    of 't': result.add '\t'
    of 'T', 'X': result.add formatTime("%H:%M:%S", tm)
    of 'u': result.add $(if wday == 0: 7 else: wday)
    of 'w': result.add $wday
    of 'x': result.add formatTime("%m/%d/%y", tm)
    of 'y': result.add two(tm.year mod 100)
    of 'Y': result.add $(tm.year + 1900)
    of 'z':
      let offset = abs(tm.gmtoff) div 60
      result.add (if tm.gmtoff < 0: "-" else: "+") & two(offset div 60) & two(offset mod 60)
    of 'Z': result.add (if tm.gmtoff == 0: "GMT" else: "")
    of '%': result.add '%'
    else:
      result.add '%'
      result.add conversion

proc hookStrftime(format: string, size: uint32, tm: LibcTm): string {.nimcall, raises: [].} =
  result = formatTime(format, tm)

  if size == 0 or uint32(result.len) >= size:
    result = ""

proc hookTimePutDate(tm: LibcTm): string {.nimcall, raises: [].} =
  hookStrftime("%m/%d/%y", 64, tm)

const errnoTexts = {
  1: "Operation not permitted", 2: "No such file or directory", 4: "Interrupted system call", 5: "I/O error",
  9: "Bad file descriptor", 11: "Try again", 12: "Out of memory", 13: "Permission denied", 16: "Device or resource busy",
  17: "File exists", 20: "Not a directory", 21: "Is a directory", 22: "Invalid argument", 24: "Too many open files",
  28: "No space left on device", 32: "Broken pipe", 36: "File name too long", 39: "Directory not empty",
  90: "Message too long", 98: "Address already in use", 99: "Cannot assign requested address",
  101: "Network is unreachable", 104: "Connection reset by peer", 107: "Transport endpoint is not connected",
  110: "Connection timed out", 111: "Connection refused", 113: "No route to host", 115: "Operation now in progress"}

proc hookStrerror(errnum: int32): string {.nimcall, raises: [].} =
  for (code, text) in errnoTexts:
    if code == errnum:
      return text
  "Unknown error " & $errnum

proc setErrnoFromWin*(code: uint32) {.raises: [].} =
  threadErrno() =
    case code
    of 0: 0
    of 2, 3, 15, 18, 53, 67, 123, 161: 2
    of 5, 19, 32, 33: 13
    of 80, 183: 17
    of 145: 39
    of 4: 24
    of 8, 14: 12
    of 39, 112: 28
    of 6: 9
    of 267: 20
    of 206: 36
    else: 5

proc hookGetenv(name: string, value: var string): bool {.nimcall, raises: [].} =
  let wide = widen(name)
  var buffer: array[2048, uint16]
  let n = getEnvironmentVariableW(wide.p, addr buffer[0], uint32(buffer.len))
  if n == 0 or n >= uint32(buffer.len):
    return false
  value = narrow(addr buffer[0], int(n))
  true

proc utf8Decode(src: string, pos: var int): int32 {.raises: [].} =
  let c = uint32(uint8(src[pos]))
  var need = 0
  var cp: uint32
  if c < 0x80: cp = c
  elif (c and 0xe0) == 0xc0: cp = c and 0x1f; need = 1
  elif (c and 0xf0) == 0xe0: cp = c and 0x0f; need = 2
  elif (c and 0xf8) == 0xf0: cp = c and 0x07; need = 3
  else: return -1
  for i in 1 .. need:
    if pos + i >= src.len:
      return -1
    let d = uint32(uint8(src[pos + i]))
    if (d and 0xc0) != 0x80:
      return -1
    cp = (cp shl 6) or (d and 0x3f)
  pos += need + 1
  cast[int32](cp)

proc hookMbstowcs(dst: ptr int32, src: string, n: uint32): uint32 {.nimcall, raises: [].} =
  let output = cast[ptr UncheckedArray[int32]](dst)
  var pos = 0
  var count = 0'u32
  while pos < src.len and src[pos] != '\0':
    if dst != nil and count >= n:
      return count
    let cp = utf8Decode(src, pos)
    if cp < 0:
      return 0xffffffff'u32
    if dst != nil:
      output[count] = cp
    inc count
  if dst != nil and count < n:
    output[count] = 0
  count

proc hookWcstombs(dst: pointer, src: seq[int32], n: uint32): uint32 {.nimcall, raises: [].} =
  let output = cast[ptr UncheckedArray[uint8]](dst)
  var count = 0'u32
  for cp in src:
    let c = cast[uint32](cp)
    if c == 0:
      break
    var bytes: array[4, uint8]
    var len = 0
    if c < 0x80:
      bytes[0] = uint8(c); len = 1
    elif c < 0x800:
      bytes[0] = uint8(0xc0 or (c shr 6)); bytes[1] = uint8(0x80 or (c and 0x3f)); len = 2
    elif c < 0x10000:
      bytes[0] = uint8(0xe0 or (c shr 12)); bytes[1] = uint8(0x80 or ((c shr 6) and 0x3f))
      bytes[2] = uint8(0x80 or (c and 0x3f)); len = 3
    elif c < 0x110000:
      bytes[0] = uint8(0xf0 or (c shr 18)); bytes[1] = uint8(0x80 or ((c shr 12) and 0x3f))
      bytes[2] = uint8(0x80 or ((c shr 6) and 0x3f)); bytes[3] = uint8(0x80 or (c and 0x3f)); len = 4
    else:
      return 0xffffffff'u32
    if dst != nil:
      if count + uint32(len) > n:
        return count
      for i in 0 ..< len:
        output[count + uint32(i)] = bytes[i]
    count += uint32(len)
  if dst != nil and count < n:
    output[count] = 0
  count

proc logLine(source: string, text: string) {.raises: [].} =
  if nbShellLog != nil:
    nbShellLog(source, text)

proc installClockHooks*() =
  let kernel = getModuleHandleA("kernel32.dll")
  if kernel != nil:
    preciseTime = cast[PreciseTimeProc](getProcAddress(kernel, "GetSystemTimePreciseAsFileTime"))
  discard queryPerformanceFrequency(counterFrequency)
  discard queryPerformanceCounter(counterStart)
  discard timeBeginPeriod(1)
  realtimeNs = epochNs
  nbEpochNsHook = epochNs
  nbSteadyNsHook = steadyNs
  nbTimeOfDayHook = proc (sec: var int32, usec: var int32) {.nimcall, raises: [].} =
    let ns = epochNs()
    sec = int32(ns div 1000000000)
    usec = int32((ns mod 1000000000) div 1000)
  nbSleepUsHook = proc (us: int32) {.nimcall, raises: [].} =
    let ms = if us <= 0: 0'u32 else: uint32((us + 999) div 1000)
    blocking:
      sleep(ms)

  nbTimeStartSec = int32(epochNs() div 1000000000)
  nbLibcLocaltimeHook = hookLocaltime
  nbLibcGmtimeHook = hookGmtime
  nbLibcMktimeHook = hookMktime
  nbLibcStrftimeHook = hookStrftime
  nbTimePutDateHook = hookTimePutDate
  nbLibcErrnoHook = proc (): int32 {.nimcall, raises: [].} = threadErrno()
  nbLibcSetErrnoHook = proc (value: int32) {.nimcall, raises: [].} = threadErrno() = value
  nbLibcStrerrorHook = hookStrerror
  nbLibcAbortHook = proc () {.nimcall, raises: [].} =
    if nbShellAbort != nil:
      nbShellAbort()
    cExit(134)
  nbLibcGetenvHook = hookGetenv
  nbLibcGeteuidHook = proc (): uint32 {.nimcall, raises: [].} = 10000'u32
  nbLibcDlsymHook = proc (handle: pointer, name: cstring): pointer {.nimcall, raises: [].} = nil
  nbLibcMbstowcsHook = hookMbstowcs
  nbLibcWcstombsHook = hookWcstombs
  nbAndroidLogWriteHook = proc (priority: int32, tag: cstring, text: cstring): int32 {.nimcall, raises: [].} =
    logLine("log " & $priority & " " & $tag, $text)
    1
  nbAndroidLogBufWriteHook = proc (writer: pointer, bufferId: int32, priority: int32, tag: cstring, text: cstring): int32 {.nimcall, raises: [].} =
    logLine("log " & $priority & " " & $tag, $text)
    1
  nbAndroidLogPrintHook = proc (priority: int32, tag: cstring, format: cstring, text: cstring): int32 {.nimcall, raises: [].} =
    logLine("log " & $priority & " " & $tag, $text)
    1
  nbLibcPutsHook = proc (text: string): int32 {.nimcall, raises: [].} =
    logLine("stdout", text)
    1
