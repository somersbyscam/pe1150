import api
import core/util/coreutiltext

proc getFileStat(T: typedesc[McFile], path: string): McFileStat {.impl: "file_getFileStat".} =
  if stdioStat(McFile.cleanPath(path), result) != 0:
    result = McFileStat()

proc cleanPath(T: typedesc[McFile], path: string): string {.impl: "file_cleanPath".} =
  var pos = 0
  var cp: int32
  var afterText = true
  while true:
    let n = utf8Iterate(path, pos, cp)
    if n < 1:
      return
    pos += int(n)
    let sep = cp == 0x2f or cp == 0x5c
    if afterText:
      if sep:
        afterText = false
      else:
        result.add utf8Encode(cp)
    elif not sep:
      result.add '/'
      result.add utf8Encode(cp)
      afterText = true

proc iterateOverDirectory(T: typedesc[McFile], path: string, details: FileIterationDetails, action: proc (a0: FileActionItem) {.closure, raises: [].}): bool {.impl: "file_iterateOverDirectory".} =
  let cleaned = McFile.cleanPath(path)
  let dir = stdioOpendir(cleaned)
  if dir == nil:
    let manager = AppPlatform_android23.getAssetManager()
    if manager == nil:
      return true
    let assets = assetOpenDir(manager, cleaned)
    var prefix = path
    if path.len == 0 or (path[^1] != '\\' and path[^1] != '/'):
      prefix.add '/'
    result = true
    var name = ""

    var noStat = McFileStat()
    if (details.flags and 1'u32) == 0:
      while assetDirNextFileName(assets, name):
        var itemPath = ""
        doAssert action != nil
        action(FileActionItem(path: addr itemPath, stat: addr noStat, size: 0))
        result = false
    else:
      while assetDirNextFileName(assets, name):
        var itemPath = prefix & name
        doAssert action != nil
        action(FileActionItem(path: addr itemPath, stat: addr noStat, size: 0))
        result = false
    assetDirClose(assets)
    return result
  var name = ""

  var st = McFileStat()
  while stdioReaddir(dir, name):
    if name == "." or name == "..":
      continue
    var entry = cleaned & "/" & name
    discard stdioStat(entry, st)
    if (details.flags and 8'u32) != 0 and (st.mode and 0x4000'u32) != 0:
      discard McFile.iterateOverDirectory(entry, details, action)
    doAssert action != nil
    action(FileActionItem(path: addr entry, stat: addr st, size: int64((uint64(st.sizeHigh) shl 32) or uint64(st.sizeLow))))
  discard stdioClosedir(dir)
  false

proc isDirectory(T: typedesc[McFile], stat: McFileStat): bool {.impl: "file_isDirectory".} =
  (stat.mode and 0x4000'u32) != 0

proc forEachIn(T: typedesc[McFile], path: string, recursive: bool, action: proc (a0: string, a1: pointer) {.closure, raises: [].}): bool {.impl: "file_forEachIn".} =
  let details = FileIterationDetails(flags: if recursive: 0xb'u32 else: 3'u32)
  McFile.iterateOverDirectory(path, details, proc (item: FileActionItem) {.closure, raises: [].} =
    if action != nil:
      action(item.path[], item.stat))

proc deleteEmptyDirectory(T: typedesc[McFile], path: string): bool {.impl: "file_deleteEmptyDirectory".} =
  stdioRmdir(McFile.cleanPath(path)) == 0

proc exists(T: typedesc[McFile], path: string): bool {.impl: "file_exists".} =
  let cleaned = McFile.cleanPath(path)
  result = stdioAccess(cleaned, 0) == 0
  if not result:
    let manager = AppPlatform_android23.getAssetManager()
    if manager != nil:
      let asset = assetOpen(manager, cleaned, 3)
      if asset != nil:
        result = true
        assetClose(asset)

proc folderExists(T: typedesc[McFile], path: string): bool {.impl: "file_folderExists".} =
  let cleaned = McFile.cleanPath(path)
  result = stdioAccess(cleaned, 0) == 0
  if not result:
    let manager = AppPlatform_android23.getAssetManager()
    if manager != nil:
      let assets = assetOpenDir(manager, cleaned)
      if assets != nil:
        var name = ""
        result = assetDirNextFileName(assets, name)
        assetDirClose(assets)

proc rename(T: typedesc[McFile], src: string, dst: string): bool {.impl: "file_rename".} =
  let source = McFile.cleanPath(src)
  let target = McFile.cleanPath(dst)
  stdioRename(source, target) == 0

proc copyFile(T: typedesc[McFile], src: string, dst: string): bool {.impl: "file_copyFile".} =
  let source = McFile.cleanPath(src)
  let target = McFile.cleanPath(dst)
  fstreamCopyFile(source, target)

proc deleteFile(T: typedesc[McFile], path: string): bool {.impl: "file_deleteFile".} =
  stdioRemove(McFile.cleanPath(path)) == 0

proc getLastModifiedDateAsLocalTime(T: typedesc[McFile], stat: McFileStat): ptr LibcTm {.impl: "file_getLastModifiedDateAsLocalTime".} =
  if libcLocaltime(stat.mtimeSec, McFile.localtimeBuffer):
    addr McFile.localtimeBuffer
  else:
    nil

proc deleteDirectory(T: typedesc[McFile], path: string, recursive: bool): bool {.impl: "file_deleteDirectory".} =
  let cleaned = McFile.cleanPath(path)
  var failed = false
  let walk = McFile.forEachIn(cleaned, true, proc (entry: string, stat: pointer) {.closure, raises: [].} =
    let gone =
      if McFile.isDirectory(cast[ptr McFileStat](stat)[]): McFile.deleteEmptyDirectory(entry)
      else: McFile.deleteFile(entry)
    if not gone:
      failed = true)
  if not walk and McFile.deleteEmptyDirectory(cleaned):
    return not failed
  false

proc isDirectory(T: typedesc[McFile], path: string): bool {.impl: "file_isDirectoryV2".} =
  McFile.isDirectory(McFile.getFileStat(McFile.cleanPath(path)))

proc getSize(T: typedesc[McFile], path: string): int64 {.impl: "file_getSize".} =
  let cleaned = McFile.cleanPath(path)
  if not McFile.isDirectory(cleaned):
    return McFile.getFileSize(cleaned)
  var total = 0'i64
  discard McFile.iterateOverDirectory(cleaned, FileIterationDetails(flags: 0xc'u32), proc (item: FileActionItem) {.closure, raises: [].} =
    total = total +% item.size)
  total

proc getFileSize(T: typedesc[McFile], path: string): int64 {.impl: "file_getFileSize".} =
  let file = stdioFopen(McFile.cleanPath(path), "rb")
  if file == nil:
    return -1
  discard stdioFseek(file, 0, 2)
  let size = stdioFtell(file)
  discard stdioFclose(file)
  int64(size)

proc createFolder(T: typedesc[McFile], path: string): bool {.impl: "file_createFolder".} =
  let parts = McFile.splitPath(McFile.cleanPath(path))
  var first = parts.len
  while first != 0:
    if McFile.exists(parts[first - 1]):
      break
    dec first
  for i in first ..< parts.len:
    if not McFile.exists(parts[i]):
      if stdioMkdir(parts[i], 0o755'u32) != 0:
        return false
  true

proc splitPath(T: typedesc[McFile], path: string): seq[string] {.impl: "file_splitPath".} =
  let cleaned = McFile.cleanPath(path)
  result = @[""]
  var pos = 0
  var cp: int32
  while true:
    let n = utf8Iterate(cleaned, pos, cp)
    if n < 1:
      break
    pos += int(n)
    if cp == 0x2f and result[^1].len != 0:
      result.add result[^1]
    result[^1].add utf8Encode(cp)

proc getRemainingSize(T: typedesc[McFile], file: ptr SFILE): int32 {.impl: "file_getRemainingSize".} =
  if file != nil:
    let position = stdioFtell(file)
    discard stdioFseek(file, 0, 2)
    let size = stdioFtell(file)
    discard stdioFseek(file, position, 0)
    return size -% position

proc stringizePath(T: typedesc[McFile], parts: seq[string]): string {.impl: "file_stringizePath".} =
  var joined = ""
  for p in parts:
    joined.add '/'
    joined.add p
  McFile.cleanPath(joined)

proc copyDirectory(T: typedesc[McFile], src: string, dst: string): bool {.impl: "file_copyDirectory".} =
  let source = McFile.cleanPath(src)
  let target = McFile.cleanPath(dst)
  var failed = false
  let walk = McFile.forEachIn(source, true, proc (entry: string, stat: pointer) {.closure, raises: [].} =
    doAssert source.len <= entry.len
    let moved = target & entry.substr(source.len)
    if not McFile.isDirectory(cast[ptr McFileStat](stat)[]):
      if not (McFile.createFolder(Util.getDirectory(moved)) and McFile.copyFile(entry, moved)):
        failed = true)
  not walk and not failed

proc getDirectoryFiles(T: typedesc[McFile], path: string): seq[string] {.impl: "file_getDirectoryFiles".} =
  let cleaned = McFile.cleanPath(path)
  var files: seq[string]
  let walk = McFile.forEachIn(cleaned, false, proc (entry: string, stat: pointer) {.closure, raises: [].} =
    if not McFile.isDirectory(cast[ptr McFileStat](stat)[]):
      files.add entry)
  if walk:
    files.setLen(0)
  files

proc getDirectoryFilesRecursive(T: typedesc[McFile], path: string): seq[string] {.impl: "file_getDirectoryFilesRecursive".} =
  let cleaned = McFile.cleanPath(path)
  var files: seq[string]
  let walk = McFile.forEachIn(cleaned, true, proc (entry: string, stat: pointer) {.closure, raises: [].} =
    if not McFile.isDirectory(cast[ptr McFileStat](stat)[]):
      files.add entry)
  if walk:
    files.setLen(0)
  files

proc getFileData(T: typedesc[McFile], path: string, offset: uint64, size: uint64, dest: var seq[uint8]): int64 {.impl: "file_getFileData".} =
  let file = stdioFopen(McFile.cleanPath(path), "rb")
  if file == nil:
    return -1
  discard stdioFseek(file, 0, 2)
  let fileSize = stdioFtell(file)
  stdioRewind(file)
  var count: uint32
  var countHigh: uint32
  if uint64(int64(fileSize)) < offset + size:
    count = uint32(fileSize) - uint32(offset)
    countHigh = 0
  else:
    count = uint32(size)
    countHigh = uint32(size shr 32)
  dest.setLen(int(count))

  discard stdioFseek(file, cast[int32](uint32(offset) or uint32(offset shr 32)), 0)
  discard stdioFread(if dest.len > 0: addr dest[0] else: nil, 1, count, file)
  discard stdioFclose(file)
  int64((uint64(countHigh) shl 32) or uint64(count))

proc createFile(T: typedesc[McFile], path: string): bool {.impl: "file_createFile".} =
  let file = stdioFopen(path, "w+b")
  if file != nil:
    discard stdioFclose(file)
  file != nil

proc writeFileData(T: typedesc[McFile], path: string, offset: uint64, size: uint64, data: seq[uint8], mode: cstring): bool {.impl: "file_writeFileData".} =
  McFile.writeFileData(path, offset, size, (if data.len > 0: unsafeAddr data[0] else: nil), mode)

proc writeFileData(T: typedesc[McFile], path: string, offset: uint64, size: uint64, data: ptr uint8, mode: cstring): bool {.impl: "file_writeFileDataV2".} =
  let cleaned = McFile.cleanPath(path)
  let file = stdioFopen(cleaned, $mode)
  if file == nil:
    return false
  discard stdioFseek(file, 0, 2)
  let fileSize = stdioFtell(file)
  stdioRewind(file)
  if uint64(int64(fileSize)) < offset:
    return false
  discard stdioFseek(file, cast[int32](uint32(offset) or uint32(offset shr 32)), 0)
  discard stdioFwrite(data, 1, uint32(size), file)
  discard stdioFclose(file)
  uint64(McFile.getFileSize(cleaned)) >= offset + size

proc getUniqueFilePathForFile(T: typedesc[McFile], path: string): string {.impl: "file_getUniqueFilePathForFile".} =
  let cleaned = McFile.cleanPath(path)
  let name = Util.getFileName(cleaned)
  let extension = Util.getExtension(cleaned)
  let directory = Util.getDirectory(cleaned)
  result = cleaned
  var n = 1'i32
  while McFile.exists(result):
    result = Util.format("%s/%s(%d).%s", [fmtArg(directory), fmtArg(name), fmtArg(n), fmtArg(extension)])
    n = n +% 1

proc getUniqueFilePathForDirectory(T: typedesc[McFile], path: string): string {.impl: "file_getUniqueFilePathForDirectory".} =
  let cleaned = McFile.cleanPath(path)
  let name = Util.getFileName(cleaned)
  let directory = Util.getDirectory(cleaned)
  result = cleaned
  var n = 1'i32
  while McFile.folderExists(result):
    result = Util.format("%s/%s(%d)", [fmtArg(directory), fmtArg(name), fmtArg(n)])
    n = n +% 1

proc createUniquePathFromSeed(T: typedesc[McFile], path: string, namer: proc (a0: int32): string {.closure, raises: [].}): string {.impl: "file_createUniquePathFromSeed".} =
  let cleaned = McFile.cleanPath(path)
  while true:
    let base = cleaned & "/"
    let seed = McFile.uniquePathSeed
    McFile.uniquePathSeed = seed +% 1
    result = base & namer(seed)
    if not McFile.folderExists(result):
      break

proc getAvailableDiskFreeSpaceAsync(T: typedesc[McFile], path: string, callback: proc (a0: uint64) {.closure, raises: [].}) {.impl: "file_getAvailableDiskFreeSpaceAsync".} =
  let cleaned = McFile.cleanPath(path)
  var space: ref uint64
  new(space)
  TaskGroup.DISK.queue(proc (): bool {.closure, raises: [].} =
    space[] = uint64(AppPlatform.singleton().calculateAvailableDiskFreeSpace(cleaned))
    true, proc () {.closure, raises: [].} =
    doAssert callback != nil
    callback(space[]), 1, -1)
