{.passL: "-lws2_32 -liphlpapi -lwinmm -lpsapi".}

{.push stackTrace: off.}

type
  Handle* = pointer
  WinBool* = int32
  FileTime* = object
    low*: uint32
    high*: uint32
  SystemInfo* = object
    oemId*: uint32
    pageSize*: uint32
    minAddress*: pointer
    maxAddress*: pointer
    activeProcessorMask*: uint
    numberOfProcessors*: uint32
    processorType*: uint32
    allocationGranularity*: uint32
    processorLevel*: uint16
    processorRevision*: uint16
  MemoryStatusEx* = object
    length*: uint32
    memoryLoad*: uint32
    totalPhys*: uint64
    availPhys*: uint64
    totalPageFile*: uint64
    availPageFile*: uint64
    totalVirtual*: uint64
    availVirtual*: uint64
    availExtendedVirtual*: uint64
  ProcessMemoryCounters* = object
    cb*: uint32
    pageFaultCount*: uint32
    peakWorkingSetSize*: uint
    workingSetSize*: uint
    quotaPeakPagedPoolUsage*: uint
    quotaPagedPoolUsage*: uint
    quotaPeakNonPagedPoolUsage*: uint
    quotaNonPagedPoolUsage*: uint
    pagefileUsage*: uint
    peakPagefileUsage*: uint
  Overlapped* = object
    internal*: uint
    internalHigh*: uint
    offset*: uint32
    offsetHigh*: uint32
    event*: Handle
  FindData* = object
    attributes*: uint32
    creationTime*: FileTime
    lastAccessTime*: FileTime
    lastWriteTime*: FileTime
    sizeHigh*: uint32
    sizeLow*: uint32
    reserved0*: uint32
    reserved1*: uint32
    fileName*: array[260, uint16]
    alternateFileName*: array[14, uint16]
  FileAttributeData* = object
    attributes*: uint32
    creationTime*: FileTime
    lastAccessTime*: FileTime
    lastWriteTime*: FileTime
    sizeHigh*: uint32
    sizeLow*: uint32
  ThreadProc* = proc (param: pointer): uint32 {.stdcall.}
  CFile* = object

const
  infinite* = 0xffffffff'u32
  invalidHandle* = cast[Handle](-1)
  fileAttributeDirectory* = 0x10'u32
  invalidFileAttributes* = 0xffffffff'u32
  genericRead* = 0x80000000'u32
  genericWrite* = 0x40000000'u32
  fileShareRead* = 1'u32
  fileShareWrite* = 2'u32
  fileShareDelete* = 4'u32
  createNew* = 1'u32
  createAlways* = 2'u32
  openExisting* = 3'u32
  openAlways* = 4'u32
  truncateExisting* = 5'u32
  fileAttributeNormal* = 0x80'u32
  pageReadonly* = 2'u32
  fileMapRead* = 4'u32
  createSuspended* = 4'u32
  stackSizeParamIsAReservation* = 0x10000'u32
  cpUtf8* = 65001'u32
  lockfileExclusiveLock* = 2'u32
  lockfileFailImmediately* = 1'u32
  movefileReplaceExisting* = 1'u32

proc closeHandle*(h: Handle): WinBool {.importc: "CloseHandle", stdcall.}
proc getLastError*(): uint32 {.importc: "GetLastError", stdcall.}
proc createThread*(security: pointer, stackSize: uint, start: ThreadProc, param: pointer, flags: uint32, id: ptr uint32): Handle {.importc: "CreateThread", stdcall.}
proc resumeThread*(h: Handle): uint32 {.importc: "ResumeThread", stdcall.}
proc waitForSingleObject*(h: Handle, ms: uint32): uint32 {.importc: "WaitForSingleObject", stdcall.}
proc switchToThread*(): WinBool {.importc: "SwitchToThread", stdcall.}
proc sleep*(ms: uint32) {.importc: "Sleep", stdcall.}
proc tlsAlloc*(): uint32 {.importc: "TlsAlloc", stdcall.}
proc tlsGetValue*(index: uint32): pointer {.importc: "TlsGetValue", stdcall.}
proc tlsSetValue*(index: uint32, value: pointer): WinBool {.importc: "TlsSetValue", stdcall.}
proc loadLibraryA*(name: cstring): Handle {.importc: "LoadLibraryA", stdcall.}
proc getModuleHandleA*(name: cstring): Handle {.importc: "GetModuleHandleA", stdcall.}
proc getProcAddress*(module: Handle, name: cstring): pointer {.importc: "GetProcAddress", stdcall.}
proc getSystemInfo*(info: var SystemInfo) {.importc: "GetSystemInfo", stdcall.}
proc globalMemoryStatusEx*(status: var MemoryStatusEx): WinBool {.importc: "GlobalMemoryStatusEx", stdcall.}
proc getCurrentProcess*(): Handle {.importc: "GetCurrentProcess", stdcall.}
proc getCurrentThread*(): Handle {.importc: "GetCurrentThread", stdcall.}
proc getCurrentProcessId*(): uint32 {.importc: "GetCurrentProcessId", stdcall.}
proc getProcessMemoryInfo*(process: Handle, counters: var ProcessMemoryCounters, size: uint32): WinBool {.importc: "GetProcessMemoryInfo", stdcall.}
proc queryPerformanceCounter*(count: var int64): WinBool {.importc: "QueryPerformanceCounter", stdcall.}
proc queryPerformanceFrequency*(frequency: var int64): WinBool {.importc: "QueryPerformanceFrequency", stdcall.}
proc getSystemTimeAsFileTime*(time: var FileTime) {.importc: "GetSystemTimeAsFileTime", stdcall.}
proc timeBeginPeriod*(period: uint32): uint32 {.importc: "timeBeginPeriod", stdcall.}
proc multiByteToWideChar*(codePage: uint32, flags: uint32, src: cstring, srcLen: int32, dst: ptr uint16, dstLen: int32): int32 {.importc: "MultiByteToWideChar", stdcall.}
proc wideCharToMultiByte*(codePage: uint32, flags: uint32, src: ptr uint16, srcLen: int32, dst: cstring, dstLen: int32, defaultChar: pointer, usedDefault: pointer): int32 {.importc: "WideCharToMultiByte", stdcall.}
proc createFileW*(name: ptr uint16, access: uint32, share: uint32, security: pointer, disposition: uint32, flags: uint32, templ: Handle): Handle {.importc: "CreateFileW", stdcall.}
proc readFile*(h: Handle, buffer: pointer, count: uint32, done: ptr uint32, overlapped: ptr Overlapped): WinBool {.importc: "ReadFile", stdcall.}
proc flushFileBuffers*(h: Handle): WinBool {.importc: "FlushFileBuffers", stdcall.}
proc getFileSizeEx*(h: Handle, size: var int64): WinBool {.importc: "GetFileSizeEx", stdcall.}
proc lockFileEx*(h: Handle, flags: uint32, reserved: uint32, low: uint32, high: uint32, overlapped: ptr Overlapped): WinBool {.importc: "LockFileEx", stdcall.}
proc unlockFileEx*(h: Handle, reserved: uint32, low: uint32, high: uint32, overlapped: ptr Overlapped): WinBool {.importc: "UnlockFileEx", stdcall.}
proc createFileMappingW*(file: Handle, security: pointer, protect: uint32, sizeHigh: uint32, sizeLow: uint32, name: ptr uint16): Handle {.importc: "CreateFileMappingW", stdcall.}
proc mapViewOfFile*(mapping: Handle, access: uint32, offsetHigh: uint32, offsetLow: uint32, bytes: uint): pointer {.importc: "MapViewOfFile", stdcall.}
proc unmapViewOfFile*(base: pointer): WinBool {.importc: "UnmapViewOfFile", stdcall.}
proc getFileAttributesW*(name: ptr uint16): uint32 {.importc: "GetFileAttributesW", stdcall.}
proc getFileAttributesExW*(name: ptr uint16, level: int32, data: var FileAttributeData): WinBool {.importc: "GetFileAttributesExW", stdcall.}
proc createDirectoryW*(name: ptr uint16, security: pointer): WinBool {.importc: "CreateDirectoryW", stdcall.}
proc removeDirectoryW*(name: ptr uint16): WinBool {.importc: "RemoveDirectoryW", stdcall.}
proc deleteFileW*(name: ptr uint16): WinBool {.importc: "DeleteFileW", stdcall.}
proc moveFileExW*(source: ptr uint16, target: ptr uint16, flags: uint32): WinBool {.importc: "MoveFileExW", stdcall.}
proc copyFileW*(source: ptr uint16, target: ptr uint16, failIfExists: WinBool): WinBool {.importc: "CopyFileW", stdcall.}
proc findFirstFileW*(pattern: ptr uint16, data: var FindData): Handle {.importc: "FindFirstFileW", stdcall.}
proc findNextFileW*(h: Handle, data: var FindData): WinBool {.importc: "FindNextFileW", stdcall.}
proc findClose*(h: Handle): WinBool {.importc: "FindClose", stdcall.}
proc getEnvironmentVariableW*(name: ptr uint16, buffer: ptr uint16, size: uint32): uint32 {.importc: "GetEnvironmentVariableW", stdcall.}

proc wfopen*(path: ptr uint16, mode: ptr uint16): ptr CFile {.importc: "_wfopen", cdecl.}
proc cfclose*(f: ptr CFile): int32 {.importc: "fclose", cdecl.}
proc cfread*(dst: pointer, size: csize_t, count: csize_t, f: ptr CFile): csize_t {.importc: "fread", cdecl.}
proc cfwrite*(src: pointer, size: csize_t, count: csize_t, f: ptr CFile): csize_t {.importc: "fwrite", cdecl.}
proc cfseek64*(f: ptr CFile, offset: int64, origin: int32): int32 {.importc: "_fseeki64", cdecl.}
proc cftell64*(f: ptr CFile): int64 {.importc: "_ftelli64", cdecl.}
proc cfflush*(f: ptr CFile): int32 {.importc: "fflush", cdecl.}
proc cfeof*(f: ptr CFile): int32 {.importc: "feof", cdecl.}
proc cfgets*(buffer: cstring, size: int32, f: ptr CFile): cstring {.importc: "fgets", cdecl.}
proc cfileno*(f: ptr CFile): int32 {.importc: "_fileno", cdecl.}
proc ccommit*(fd: int32): int32 {.importc: "_commit", cdecl.}
proc cmalloc*(size: csize_t): pointer {.importc: "malloc", cdecl.}
proc ccalloc*(count: csize_t, size: csize_t): pointer {.importc: "calloc", cdecl.}
proc cfree*(p: pointer) {.importc: "free", cdecl.}

type
  WideBuf* = object
    data*: seq[uint16]

proc widen*(s: string): WideBuf {.raises: [].} =
  result.data = newSeq[uint16](s.len + 1)
  if s.len != 0:
    let n = multiByteToWideChar(cpUtf8, 0, cstring(s), int32(s.len), addr result.data[0], int32(s.len))
    result.data.setLen(n + 1)
    result.data[n] = 0

proc p*(w: WideBuf): ptr uint16 {.inline.} =
  unsafeAddr w.data[0]

proc narrow*(src: ptr uint16, len: int): string {.raises: [].} =
  if len == 0:
    return ""
  result = newString(len * 3)
  let n = wideCharToMultiByte(cpUtf8, 0, src, int32(len), cstring(result), int32(result.len), nil, nil)
  result.setLen(n)

proc narrowZ*(src: ptr uint16): string {.raises: [].} =
  let a = cast[ptr UncheckedArray[uint16]](src)
  var n = 0
  while a[n] != 0:
    inc n
  narrow(src, n)

proc fileTimeToUnix*(t: FileTime): int64 {.raises: [].} =
  let ticks = (int64(t.high) shl 32) or int64(t.low)
  (ticks - 116444736000000000'i64) div 10000000'i64

proc fileTimeToUnixNs*(t: FileTime): int64 {.raises: [].} =
  let ticks = (int64(t.high) shl 32) or int64(t.low)
  (ticks - 116444736000000000'i64) * 100
