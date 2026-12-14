import std/strutils
import api
import winbase, winthread, winclock, winfd

var nbShellRoot*: string

proc toNative*(path: string): string {.raises: [].} =
  var parts: seq[string]
  var part = ""
  for i in 0 .. path.len:
    if i == path.len or path[i] == '/' or path[i] == '\\':
      if part == "..":
        if parts.len != 0:
          parts.setLen(parts.len - 1)
      elif part.len != 0 and part != ".":
        parts.add part
      part = ""
    else:
      part.add path[i]
  result = nbShellRoot
  for p in parts:
    result.add '\\'
    result.add p

proc openOsfhandle(handle: int, flags: int32): int32 {.importc: "_open_osfhandle", cdecl.}
proc wfdopen(fd: int32, mode: ptr uint16): ptr CFile {.importc: "_wfdopen", cdecl.}
proc getOsfhandle(fd: int32): int {.importc: "_get_osfhandle", cdecl.}

const
  shareAll = fileShareRead or fileShareWrite or fileShareDelete
  backupSemantics = 0x02000000'u32
  oAppend = 0x8'i32
  oBinary = 0x8000'i32

proc failed(): int32 {.raises: [].} =
  setErrnoFromWin(getLastError())
  -1

proc openStream*(path: string, mode: string): ptr CFile {.raises: [].} =
  var access = 0'u32
  var disposition = openExisting
  var flags = oBinary
  var plus = false
  for c in mode:
    if c == '+':
      plus = true
  if mode.len == 0:
    threadErrno() = 22
    return nil
  case mode[0]
  of 'r':
    access = genericRead
  of 'w':
    access = genericWrite
    disposition = createAlways
  of 'a':
    access = genericWrite
    disposition = openAlways
    flags = flags or oAppend
  else:
    threadErrno() = 22
    return nil
  if plus:
    access = genericRead or genericWrite
  let wide = widen(toNative(path))
  let handle = createFileW(wide.p, access, shareAll, nil, disposition, fileAttributeNormal, nil)
  if handle == invalidHandle:
    discard failed()
    return nil
  let fd = openOsfhandle(cast[int](handle), flags)
  if fd < 0:
    discard closeHandle(handle)
    threadErrno() = 24
    return nil
  var crtMode = $mode[0]
  if plus:
    crtMode.add '+'
  crtMode.add 'b'
  let wideMode = widen(crtMode)
  result = wfdopen(fd, wideMode.p)
  if result == nil:
    threadErrno() = 12

proc cf(file: ptr SFILE): ptr CFile {.inline.} =
  cast[ptr CFile](file)

proc hookFopen(path: string, mode: string): ptr SFILE {.nimcall, raises: [].} =
  cast[ptr SFILE](openStream(path, mode))

proc hookFclose(file: ptr SFILE): int32 {.nimcall, raises: [].} =
  cfclose(cf(file))

proc hookFread(dst: pointer, size: uint32, count: uint32, file: ptr SFILE): uint32 {.nimcall, raises: [].} =
  uint32(cfread(dst, csize_t(size), csize_t(count), cf(file)))

proc hookFwrite(src: pointer, size: uint32, count: uint32, file: ptr SFILE): uint32 {.nimcall, raises: [].} =
  result = uint32(cfwrite(src, csize_t(size), csize_t(count), cf(file)))
  if result != count:
    threadErrno() = 28

proc hookFseek(file: ptr SFILE, offset: int32, origin: int32): int32 {.nimcall, raises: [].} =
  cfseek64(cf(file), int64(offset), origin)

proc hookFtell(file: ptr SFILE): int32 {.nimcall, raises: [].} =
  int32(cftell64(cf(file)))

proc hookRewind(file: ptr SFILE) {.nimcall, raises: [].} =
  discard cfseek64(cf(file), 0, 0)

proc hookFeof(file: ptr SFILE): int32 {.nimcall, raises: [].} =
  cfeof(cf(file))

proc hookFflush(file: ptr SFILE): int32 {.nimcall, raises: [].} =
  cfflush(cf(file))

proc hookFgets(file: ptr SFILE, size: int32, line: var string): bool {.nimcall, raises: [].} =
  if size <= 0:
    return false
  var buffer = newString(size)
  if cfgets(cstring(buffer), size, cf(file)) == nil:
    return false
  line = $cstring(buffer)
  true

proc hookFprintf(file: ptr SFILE, text: string): int32 {.nimcall, raises: [].} =
  if text.len == 0:
    return 0
  int32(cfwrite(unsafeAddr text[0], 1, csize_t(text.len), cf(file)))

proc hookFputs(text: cstring, file: ptr SFILE): int32 {.nimcall, raises: [].} =
  let n = text.len
  if n != 0 and cfwrite(text, 1, csize_t(n), cf(file)) != csize_t(n):
    return -1
  1

const goneMark = ".~nbgone"

var goneCounter: uint32

proc isGoneName(name: string): bool =
  name.len > goneMark.len and name.find(goneMark) >= 0

proc unlinkNative(native: string): bool {.raises: [].} =
  let wide = widen(native)
  let aside = widen(native & goneMark & $add32(addr goneCounter, 1))
  if moveFileExW(wide.p, aside.p, 0) != 0:
    if deleteFileW(aside.p) != 0:
      return true

    discard moveFileExW(aside.p, wide.p, 0)
    return false
  deleteFileW(wide.p) != 0

proc hookRemove(path: string): int32 {.nimcall, raises: [].} =
  let native = toNative(path)
  let wide = widen(native)
  let attributes = getFileAttributesW(wide.p)
  if attributes == invalidFileAttributes:
    return failed()
  let ok = if (attributes and fileAttributeDirectory) != 0: removeDirectoryW(wide.p) != 0 else: unlinkNative(native)
  if not ok: failed() else: 0

proc hookUnlink(path: string): int32 {.nimcall, raises: [].} =
  if not unlinkNative(toNative(path)): failed() else: 0

proc hookRename(source: string, target: string): int32 {.nimcall, raises: [].} =
  let nativeTarget = toNative(target)
  let wideSource = widen(toNative(source))
  let wideTarget = widen(nativeTarget)
  if moveFileExW(wideSource.p, wideTarget.p, movefileReplaceExisting) != 0:
    return 0
  let code = getLastError()
  if code == 5 or code == 32:

    let attributes = getFileAttributesW(wideTarget.p)
    if attributes != invalidFileAttributes and (attributes and fileAttributeDirectory) == 0 and unlinkNative(nativeTarget):
      if moveFileExW(wideSource.p, wideTarget.p, movefileReplaceExisting) != 0:
        return 0
      return failed()
  setErrnoFromWin(code)
  -1
proc hookMkdir(path: string, mode: uint32): int32 {.nimcall, raises: [].} =
  let wide = widen(toNative(path))
  if createDirectoryW(wide.p, nil) == 0: failed() else: 0

proc hookRmdir(path: string): int32 {.nimcall, raises: [].} =
  let wide = widen(toNative(path))
  if removeDirectoryW(wide.p) == 0: failed() else: 0

proc hookAccess(path: string, mode: int32): int32 {.nimcall, raises: [].} =
  let wide = widen(toNative(path))
  if getFileAttributesW(wide.p) == invalidFileAttributes: failed() else: 0

proc hookStat(path: string, stat: var McFileStat): int32 {.nimcall, raises: [].} =
  let wide = widen(toNative(path))
  var data: FileAttributeData
  if getFileAttributesExW(wide.p, 0, data) == 0:
    return failed()
  stat = McFileStat()
  if (data.attributes and fileAttributeDirectory) != 0:
    stat.mode = 0x41ed
  else:
    stat.mode = 0x81a4
    stat.sizeLow = data.sizeLow
    stat.sizeHigh = data.sizeHigh
  stat.mtimeSec = int32(fileTimeToUnix(data.lastWriteTime))
  0

type
  DirRec = object
    handle: Handle
    data: FindData
    pending: bool

proc hookOpendir(path: string): pointer {.nimcall, raises: [].} =
  let native = toNative(path)
  let wide = widen(native)
  let attributes = getFileAttributesW(wide.p)
  if attributes == invalidFileAttributes:
    discard failed()
    return nil
  if (attributes and fileAttributeDirectory) == 0:
    threadErrno() = 20
    return nil
  let dir = cast[ptr DirRec](ccalloc(1, csize_t(sizeof(DirRec))))
  let pattern = widen(native & "\\*")
  dir.handle = findFirstFileW(pattern.p, dir.data)
  dir.pending = dir.handle != invalidHandle
  dir

proc hookReaddir(dir: pointer, name: var string): bool {.nimcall, raises: [].} =
  let d = cast[ptr DirRec](dir)
  if d == nil or not d.pending:
    return false
  while true:
    name = narrowZ(addr d.data.fileName[0])
    d.pending = findNextFileW(d.handle, d.data) != 0
    if not isGoneName(name):
      return true
    if not d.pending:
      return false

proc hookClosedir(dir: pointer): int32 {.nimcall, raises: [].} =
  let d = cast[ptr DirRec](dir)
  if d == nil:
    return -1
  if d.handle != invalidHandle:
    discard findClose(d.handle)
  cfree(d)
  0

proc hookOpen(path: string, flags: int32, mode: uint32): int32 {.nimcall, raises: [].} =
  let native = toNative(path)
  let wide = widen(native)
  let attributes = getFileAttributesW(wide.p)
  if attributes != invalidFileAttributes and (attributes and fileAttributeDirectory) != 0:

    let handle = createFileW(wide.p, 0, shareAll, nil, openExisting, backupSemantics, nil)
    if handle == invalidHandle:
      return failed()
    return fdAlloc(fdDirectory, cast[uint](handle))
  var access = genericRead
  case flags and 3
  of 1: access = genericWrite
  of 2: access = genericRead or genericWrite
  else: discard
  var disposition = openExisting
  if (flags and 0x40) != 0:
    disposition = if (flags and 0x200) != 0: createAlways else: openAlways
  elif (flags and 0x200) != 0:
    disposition = truncateExisting
  let handle = createFileW(wide.p, access, shareAll, nil, disposition, fileAttributeNormal, nil)
  if handle == invalidHandle:
    return failed()
  result = fdAlloc(fdFile, cast[uint](handle))
  if result < 0:
    discard closeHandle(handle)
    threadErrno() = 24

proc hookPread(fd: int32, dst: pointer, count: uint32, offset: int32): int32 {.nimcall, raises: [].} =
  let rec = fdGet(fd)
  if rec == nil or rec.kind != fdFile:
    threadErrno() = 9
    return -1
  var position: Overlapped
  position.offset = cast[uint32](offset)
  var done = 0'u32
  if readFile(cast[Handle](rec.handle), dst, count, addr done, addr position) == 0:
    let code = getLastError()
    if code == 38:
      return 0
    setErrnoFromWin(code)
    return -1
  int32(done)

proc hookMmap(length: uint32, prot: int32, flags: int32, fd: int32, offset: int32): pointer {.nimcall, raises: [].} =
  let failedMap = cast[pointer](-1)
  let rec = fdGet(fd)
  if rec == nil or rec.kind != fdFile:
    threadErrno() = 9
    return failedMap
  if length == 0:
    threadErrno() = 22
    return failedMap
  let mapping = createFileMappingW(cast[Handle](rec.handle), nil, pageReadonly, 0, 0, nil)
  if mapping == nil:
    discard failed()
    return failedMap

  let view = mapViewOfFile(mapping, fileMapRead, 0, cast[uint32](offset), uint(length))
  if view == nil:
    discard failed()
  discard closeHandle(mapping)
  if view == nil: failedMap else: view

proc hookMunmap(base: pointer, length: uint32): int32 {.nimcall, raises: [].} =
  if unmapViewOfFile(base) == 0: failed() else: 0

proc hookFsync(fd: int32): int32 {.nimcall, raises: [].} =
  let rec = fdGet(fd)
  if rec == nil:
    threadErrno() = 9
    return -1
  if rec.kind == fdDirectory:

    return 0
  if flushFileBuffers(cast[Handle](rec.handle)) == 0: failed() else: 0

proc hookFdatasync(file: ptr SFILE): int32 {.nimcall, raises: [].} =
  let handle = getOsfhandle(cfileno(cf(file)))
  if handle == -1:
    threadErrno() = 9
    return -1
  var ok: WinBool
  blocking:
    ok = flushFileBuffers(cast[Handle](handle))
  if ok == 0: failed() else: 0

proc hookFcntlSetLk(fd: int32, lockType: int16): int32 {.nimcall, raises: [].} =
  let rec = fdGet(fd)
  if rec == nil or rec.kind != fdFile:
    threadErrno() = 9
    return -1
  var range: Overlapped
  if lockType == 2:
    if unlockFileEx(cast[Handle](rec.handle), 0, 0xffffffff'u32, 0x7fffffff'u32, addr range) == 0:
      return failed()
    return 0
  if lockFileEx(cast[Handle](rec.handle), lockfileExclusiveLock or lockfileFailImmediately, 0, 0xffffffff'u32, 0x7fffffff'u32, addr range) == 0:
    threadErrno() = 11
    return -1
  0

var nbSocketClose*: proc (rec: ptr FdRec): int32 {.nimcall, raises: [].}

proc hookClose(fd: int32): int32 {.nimcall, raises: [].} =
  let rec = fdGet(fd)
  if rec == nil:
    threadErrno() = 9
    return -1
  result = 0
  if rec.kind == fdSocket:
    if nbSocketClose != nil:
      result = nbSocketClose(rec)
  elif closeHandle(cast[Handle](rec.handle)) == 0:
    result = failed()
  fdRelease(fd)

type
  StreamRec = object
    file: ptr CFile
    state: int32
    lastWasRead: bool

proc hookFstreamOpen(path: string, mode: int32): pointer {.nimcall, raises: [].} =
  let stream = cast[ptr StreamRec](ccalloc(1, csize_t(sizeof(StreamRec))))
  var text = ""
  case mode and (8 or 16 or 32 or 1)
  of 16, 16 or 32: text = "w"
  of 1, 16 or 1: text = "a"
  of 8: text = "r"
  of 8 or 16: text = "r+"
  of 8 or 16 or 32: text = "w+"
  of 8 or 1, 8 or 16 or 1: text = "a+"
  else: text = ""
  if text.len != 0:
    stream.file = openStream(path, text)
  if stream.file == nil:
    stream.state = 4
  elif (mode and 2) != 0:
    discard cfseek64(stream.file, 0, 2)
  stream

proc hookFstreamRdstate(stream: pointer): int32 {.nimcall, raises: [].} =
  cast[ptr StreamRec](stream).state

proc hookFstreamGetline(stream: pointer, delimiter: uint8, text: var string) {.nimcall, raises: [].} =
  let s = cast[ptr StreamRec](stream)
  text = ""
  if s.state != 0 or s.file == nil:
    s.state = s.state or 4
    return
  var extracted = false
  var buffer: array[4096, uint8]
  var done = false
  s.lastWasRead = true
  while not done:
    let n = int(cfread(addr buffer[0], 1, csize_t(buffer.len), s.file))
    if n == 0:
      s.state = s.state or 2
      break
    for i in 0 ..< n:
      extracted = true
      if buffer[i] == delimiter:

        discard cfseek64(s.file, int64(i + 1 - n), 1)
        done = true
        break
      text.add char(buffer[i])
  if not extracted:
    s.state = s.state or 4

proc hookFstreamWrite(stream: pointer, text: string) {.nimcall, raises: [].} =
  let s = cast[ptr StreamRec](stream)
  if s.state != 0 or s.file == nil:
    s.state = s.state or 1
    return
  if s.lastWasRead:
    discard cfseek64(s.file, 0, 1)
    s.lastWasRead = false
  if text.len != 0 and cfwrite(unsafeAddr text[0], 1, csize_t(text.len), s.file) != csize_t(text.len):
    s.state = s.state or 1

proc hookFstreamClose(stream: pointer) {.nimcall, raises: [].} =
  let s = cast[ptr StreamRec](stream)
  if s.file == nil or cfclose(s.file) != 0:
    s.state = s.state or 4
  s.file = nil

proc hookFstreamDestroy(stream: pointer) {.nimcall, raises: [].} =
  let s = cast[ptr StreamRec](stream)
  if s == nil:
    return
  if s.file != nil:
    discard cfclose(s.file)
  cfree(s)

proc hookFstreamWriteText(path: string, text: string): bool {.nimcall, raises: [].} =
  let file = openStream(path, "w")
  if file == nil:
    return false
  result = text.len == 0 or cfwrite(unsafeAddr text[0], 1, csize_t(text.len), file) == csize_t(text.len)
  if cfclose(file) != 0:
    result = false

proc hookFstreamCopyFile(source: string, target: string): bool {.nimcall, raises: [].} =
  let input = openStream(source, "r")
  if input == nil:
    return false
  let output = openStream(target, "w")
  if output == nil:
    discard cfclose(input)
    return false
  result = true
  var buffer: array[65536, uint8]
  while true:
    let n = cfread(addr buffer[0], 1, csize_t(buffer.len), input)
    if n == 0:
      break
    if cfwrite(addr buffer[0], 1, n, output) != n:
      result = false
      break
  discard cfclose(input)
  if cfclose(output) != 0:
    result = false

var shellStderr: ptr CFile

proc installFileHooks*(stderrPath: string) =
  nbStdioFopenHook = hookFopen
  nbStdioFcloseHook = hookFclose
  nbStdioFreadHook = hookFread
  nbStdioFwriteHook = hookFwrite
  nbStdioFseekHook = hookFseek
  nbStdioFtellHook = hookFtell
  nbStdioRewindHook = hookRewind
  nbStdioFeofHook = hookFeof
  nbStdioFflushHook = hookFflush
  nbStdioFgetsHook = hookFgets
  nbStdioFprintfHook = hookFprintf
  nbStdioFputsHook = hookFputs
  nbStdioRemoveHook = hookRemove
  nbLibcUnlinkHook = hookUnlink
  nbStdioRenameHook = hookRename
  nbStdioMkdirHook = hookMkdir
  nbStdioRmdirHook = hookRmdir
  nbStdioAccessHook = hookAccess
  nbStdioStatHook = hookStat
  nbStdioOpendirHook = hookOpendir
  nbStdioReaddirHook = hookReaddir
  nbStdioClosedirHook = hookClosedir
  nbPosixOpenHook = hookOpen
  nbPosixPreadHook = hookPread
  nbPosixMmapHook = hookMmap
  nbPosixMunmapHook = hookMunmap
  nbPosixFsyncHook = hookFsync
  nbPosixFdatasyncHook = hookFdatasync
  nbPosixFcntlSetLkHook = hookFcntlSetLk
  nbLibcCloseHook = hookClose
  nbFstreamOpenHook = hookFstreamOpen
  nbFstreamRdstateHook = hookFstreamRdstate
  nbFstreamGetlineHook = hookFstreamGetline
  nbFstreamWriteHook = hookFstreamWrite
  nbFstreamCloseHook = hookFstreamClose
  nbFstreamDestroyHook = hookFstreamDestroy
  nbFstreamWriteTextHook = hookFstreamWriteText
  nbFstreamCopyFileHook = hookFstreamCopyFile
  nbLibcChmodHook = proc (path: string, mode: uint32): int32 {.nimcall, raises: [].} = 0
  if stderrPath.len != 0:
    shellStderr = openStream(stderrPath, "a")
  nbLibcStderrHook = proc (): ptr SFILE {.nimcall, raises: [].} = cast[ptr SFILE](shellStderr)
