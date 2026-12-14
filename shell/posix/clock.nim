import api
import ./threads

when defined(android):
  {.passL: "-llog -ldl".}
else:
  {.passL: "-ldl".}

type CTm {.importc: "struct tm", header: "<time.h>", bycopy.} = object
  sec {.importc: "tm_sec".}: cint
  min {.importc: "tm_min".}: cint
  hour {.importc: "tm_hour".}: cint
  mday {.importc: "tm_mday".}: cint
  mon {.importc: "tm_mon".}: cint
  year {.importc: "tm_year".}: cint
  wday {.importc: "tm_wday".}: cint
  yday {.importc: "tm_yday".}: cint
  isdst {.importc: "tm_isdst".}: cint
  gmtoff {.importc: "tm_gmtoff".}: clong

proc cClock(monotonic: cint): int64 {.importc: "synClock", cdecl.}
proc cSleep(us: int32) {.importc: "synSleep", cdecl.}
type NativeTime = (when defined(musl): int64 else: clong)
proc cLocaltime(t: ptr NativeTime, tm: var CTm): ptr CTm {.importc: "localtime_r", header: "<time.h>".}
proc cGmtime(t: ptr NativeTime, tm: var CTm): ptr CTm {.importc: "gmtime_r", header: "<time.h>".}
proc cMktime(tm: var CTm): NativeTime {.importc: "mktime", header: "<time.h>".}
proc cStrftime(dst: cstring, size: csize_t, format: cstring, tm: var CTm): csize_t {.importc: "strftime", header: "<time.h>".}
proc cExit(code: int32) {.importc: "_exit", header: "<unistd.h>".}
proc cGeteuid(): uint32 {.importc: "geteuid", header: "<unistd.h>".}
proc cStrerror(code: cint): cstring {.importc: "strerror", header: "<string.h>".}
proc cGetenv(name: cstring): cstring {.importc: "getenv", header: "<stdlib.h>".}
proc cDlsym(handle: pointer, name: cstring): pointer {.importc: "dlsym", header: "<dlfcn.h>".}
var rtldDefault {.importc: "RTLD_DEFAULT", header: "<dlfcn.h>".}: pointer
when defined(android):
  proc cLog(priority: cint, tag, text: cstring): cint {.importc: "__android_log_write", header: "<android/log.h>".}

var
  counterStart: int64
  nbShellAbort*: proc () {.nimcall, raises: [].}
  nbShellLog*: proc (source: string, text: string) {.nimcall, raises: [].}

proc epochNs(): int64 {.nimcall, raises: [].} = cClock(0)
proc steadyNs(): int64 {.nimcall, raises: [].} = cClock(1) - counterStart
proc shellSteadyNs*(): int64 {.raises: [].} = steadyNs()

proc fromCTm(tm: CTm, into: var LibcTm) =
  into.sec = tm.sec
  into.min = tm.min
  into.hour = tm.hour
  into.mday = tm.mday
  into.mon = tm.mon
  into.year = tm.year
  into.wday = tm.wday
  into.yday = tm.yday
  into.isdst = tm.isdst
  into.gmtoff = int32(tm.gmtoff)
  into.zone = nil

proc toCTm(tm: LibcTm): CTm =
  CTm(sec: tm.sec, min: tm.min, hour: tm.hour, mday: tm.mday, mon: tm.mon, year: tm.year, wday: tm.wday,
    yday: tm.yday, isdst: tm.isdst, gmtoff: tm.gmtoff)


proc hookLocaltime(time: int32, tm: var LibcTm): bool {.nimcall, raises: [].} =
  var t = NativeTime(time)
  var local: CTm
  if cLocaltime(addr t, local) == nil:
    return false
  fromCTm(local, tm)
  true

proc hookGmtime(time: int32, tm: var LibcTm): bool {.nimcall, raises: [].} =
  var t = NativeTime(time)
  var utc: CTm
  if cGmtime(addr t, utc) == nil:
    return false
  fromCTm(utc, tm)
  true

proc hookMktime(tm: var LibcTm): int32 {.nimcall, raises: [].} =
  var c = toCTm(tm)
  let t = cMktime(c)
  if t < low(int32) or t > high(int32):
    return -1
  fromCTm(c, tm)
  int32(t)

proc hookStrftime(format: string, size: uint32, tm: LibcTm): string {.nimcall, raises: [].} =
  if size == 0:
    return ""
  var c = toCTm(tm)
  result = newString(int(min(size, 65536'u32)))
  let count = cStrftime(cstring(result), csize_t(result.len), format.cstring, c)
  result.setLen(int(count))

proc hookTimePutDate(tm: LibcTm): string {.nimcall, raises: [].} =
  hookStrftime("%m/%d/%y", 64, tm)

proc hookStrerror(errnum: int32): string {.nimcall, raises: [].} = $cStrerror(errnum)

proc hookGetenv(name: string, value: var string): bool {.nimcall, raises: [].} =
  let p = cGetenv(name.cstring)
  if p == nil:
    return false
  value = $p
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


proc logLine(priority: int32, tag, text: cstring): int32 {.raises: [].} =
  if text == nil:
    return 0
  let source = if tag == nil: cstring("synonim") else: tag
  if nbShellLog != nil:
    nbShellLog($source, $text)
  when defined(android):
    result = cLog(priority, source, text)

proc shellLog*(text: string, priority = 4'i32) {.raises: [].} =
  discard logLine(priority, "synonim", text.cstring)

proc installClockHooks*() =
  counterStart = cClock(1)
  realtimeNs = epochNs
  nbEpochNsHook = epochNs
  nbSteadyNsHook = steadyNs
  nbTimeOfDayHook = proc (sec: var int32, usec: var int32) {.nimcall, raises: [].} =
    let ns = epochNs()
    sec = int32(ns div 1000000000)
    usec = int32((ns mod 1000000000) div 1000)
  nbSleepUsHook = proc (us: int32) {.nimcall, raises: [].} =
    cSleep(us)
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
  nbLibcGeteuidHook = proc (): uint32 {.nimcall, raises: [].} = cGeteuid()
  nbLibcDlsymHook = proc (handle: pointer, name: cstring): pointer {.nimcall, raises: [].} =
    let native = if handle == cast[pointer](nbRtldDefault): rtldDefault else: handle
    cDlsym(native, name)
  nbLibcMbstowcsHook = hookMbstowcs
  nbLibcWcstombsHook = hookWcstombs
  nbAndroidLogWriteHook = proc (priority: int32, tag: cstring, text: cstring): int32 {.nimcall, raises: [].} =
    logLine(priority, tag, text)
  nbAndroidLogBufWriteHook = proc (writer: pointer, bufferId: int32, priority: int32, tag: cstring, text: cstring): int32 {.nimcall, raises: [].} =
    logLine(priority, tag, text)
  nbAndroidLogPrintHook = proc (priority: int32, tag: cstring, format: cstring, text: cstring): int32 {.nimcall, raises: [].} =
    logLine(priority, tag, text)
  nbLibcPutsHook = proc (text: string): int32 {.nimcall, raises: [].} =
    logLine(4, "stdout", text.cstring)
