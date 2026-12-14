import api
import ./fd
import ./sync
export fd

proc ccalloc(n, size: csize_t): pointer {.importc: "calloc", header: "<stdlib.h>".}
proc cfree(p: pointer) {.importc: "free", header: "<stdlib.h>".}

var nbShellRoot*: string
when defined(android):
  var externalRoot*: string
  const externalMount* = "/external"

proc toNative*(path: string): string {.raises: [].} =
  if nbShellRoot.len == 0:
    return ""
  var parts: seq[string]
  var part = ""
  for i in 0 .. path.len:
    if i == path.len or path[i] in {'/', '\\', '\0'}:
      if part == "..":
        if parts.len != 0:
          parts.setLen(parts.len - 1)
      elif part.len != 0 and part != ".":
        parts.add part
      if i < path.len and path[i] == '\0':
        break
      part = ""
    else:
      part.add path[i]
  result = nbShellRoot
  when defined(android):
    if parts.len > 0 and parts[0] == externalMount[1 .. ^1]:
      if externalRoot.len == 0: return ""
      result = externalRoot
      parts.delete(0)
  for p in parts:
    result.add '/'
    result.add p

proc openStream*(path, mode: string): ptr CFile {.raises: [].} =
  cfopen(toNative(path).cstring, mode.cstring)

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


proc hookRemove(path: string): int32 {.nimcall, raises: [].} =
  cRemove(toNative(path).cstring)

proc hookUnlink(path: string): int32 {.nimcall, raises: [].} =
  cUnlink(toNative(path).cstring)

proc hookRename(source, target: string): int32 {.nimcall, raises: [].} =
  cRename(toNative(source).cstring, toNative(target).cstring)

proc hookMkdir(path: string, mode: uint32): int32 {.nimcall, raises: [].} =
  cMkdir(toNative(path).cstring, mode)

proc hookRmdir(path: string): int32 {.nimcall, raises: [].} =
  cRmdir(toNative(path).cstring)

proc hookAccess(path: string, mode: int32): int32 {.nimcall, raises: [].} =
  cAccess(toNative(path).cstring, mode)

proc hookStat(path: string, stat: var McFileStat): int32 {.nimcall, raises: [].} =
  stat = McFileStat()
  cStat(toNative(path).cstring, stat.mode, stat.sizeLow, stat.sizeHigh, stat.mtimeSec)

proc hookOpendir(path: string): pointer {.nimcall, raises: [].} =
  cOpendir(toNative(path).cstring)

proc hookReaddir(dir: pointer, name: var string): bool {.nimcall, raises: [].} =
  if dir == nil:
    return false
  let entry = cReaddir(dir)
  if entry == nil:
    return false
  name = $entry
  true

proc hookClosedir(dir: pointer): int32 {.nimcall, raises: [].} =
  if dir == nil:
    return -1
  cClosedir(dir)

proc hookOpen(path: string, flags: int32, mode: uint32): int32 {.nimcall, raises: [].} =
  cOpen(toNative(path).cstring, flags, mode)

proc hookPread(fd: int32, dst: pointer, count: uint32, offset: int32): int32 {.nimcall, raises: [].} =
  int32(cPread(fd, dst, csize_t(count), clong(offset)))

proc hookMmap(length: uint32, prot, flags, fd, offset: int32): pointer {.nimcall, raises: [].} =
  cMmap(nil, csize_t(length), prot, flags, fd, clong(offset))

proc hookMunmap(base: pointer, length: uint32): int32 {.nimcall, raises: [].} =
  cMunmap(base, csize_t(length))

proc hookFsync(fd: int32): int32 {.nimcall, raises: [].} =
  cFsync(fd)

proc hookFdatasync(file: ptr SFILE): int32 {.nimcall, raises: [].} =
  cFdatasync(cfileno(cf(file)))

proc hookFcntlSetLk(fd: int32, lockType: int16): int32 {.nimcall, raises: [].} =
  cLockFile(fd, lockType)

proc hookClose(fd: int32): int32 {.nimcall, raises: [].} =
  cClose(fd)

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
      result = cferror(input) == 0
      break
    if cfwrite(addr buffer[0], 1, n, output) != n:
      result = false
      break
  discard cfclose(input)
  if cfclose(output) != 0:
    result = false


proc installFileHooks*(root: string) =
  nbShellRoot = root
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
  nbLibcChmodHook = proc (path: string, mode: uint32): int32 {.nimcall, raises: [].} =
    cChmod(toNative(path).cstring, mode)
  nbLibcStderrHook = proc (): ptr SFILE {.nimcall, raises: [].} = cast[ptr SFILE](cStderr())
