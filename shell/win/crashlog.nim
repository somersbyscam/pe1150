import std/strutils

proc capture(skip, count: uint32, frames: ptr pointer, hash: pointer): uint16
  {.importc: "RtlCaptureStackBackTrace", stdcall.}
proc moduleHandle(name: cstring): pointer {.importc: "GetModuleHandleA", stdcall.}
proc threadId(): uint32 {.importc: "GetCurrentThreadId", stdcall.}
proc messageBox(window: pointer, message, title: cstring, flags: uint32): int32
  {.importc: "MessageBoxA", stdcall.}

type LogWriter = proc (message: string) {.nimcall, raises: [], tags: [WriteIOEffect], gcsafe.}
var writeLog: LogWriter

type NativeStack* = object
  frames: array[48, pointer]
  count: uint16
  thread: uint32

proc captureStack*(): NativeStack =
  result.count = capture(0, uint32(result.frames.len), addr result.frames[0], nil)
  result.thread = threadId()

proc logStack*(stack: NativeStack) =
  if writeLog == nil or stack.count == 0: return
  let base = cast[uint](moduleHandle(nil))
  writeLog("native stack " & hostCPU & " thread " & $stack.thread & " base " & base.toHex)
  for index in 0 ..< int(stack.count):
    writeLog("  " & cast[uint](stack.frames[index]).toHex)

proc reportFailure(message: string) {.nimcall, raises: [], tags: [WriteIOEffect], gcsafe.} =
  let stack = captureStack()
  writeLog(message.strip())
  logStack(stack)
  when not defined(testCrashLog):
    discard messageBox(nil, message.cstring, nil, 0)

proc enableCrashLog*(writer: LogWriter) =
  writeLog = writer
  errorMessageWriter = reportFailure
