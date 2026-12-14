import std/tables
import api
import winbase, winzlib

type
  Entry = object
    offset: int64
    packedSize: int64
    size: int64
    stored: bool
  AssetRec = object
    data: pointer
    size: int64
    position: int64
  AssetDirRec = object
    names: seq[string]
    next: int

var
  archive: Handle
  entries: Table[string, Entry]
  folders: Table[string, seq[string]]
  assetDirectory: string
  assetOverlay: string
  assetsOpened*: int
  assetBytes*: int64

proc readAt(offset: int64, dst: pointer, count: int): bool =
  var position: Overlapped
  position.offset = uint32(offset and 0xffffffff)
  position.offsetHigh = uint32(offset shr 32)
  var done = 0'u32
  readFile(archive, dst, uint32(count), addr done, addr position) != 0 and int(done) == count

proc u16(b: openArray[uint8], at: int): int = int(b[at]) or (int(b[at + 1]) shl 8)
proc u32(b: openArray[uint8], at: int): int64 =
  int64(b[at]) or (int64(b[at + 1]) shl 8) or (int64(b[at + 2]) shl 16) or (int64(b[at + 3]) shl 24)

proc cleanName(path: string): string =
  var start = 0
  var stop = path.len
  while start < stop and (path[start] == '/' or path[start] == '\\'):
    inc start
  while stop > start and (path[stop - 1] == '/' or path[stop - 1] == '\\'):
    dec stop
  result = path[start ..< stop]
  for c in result.mitems:
    if c == '\\':
      c = '/'

proc addFolderEntry(name: string) =
  var cut = -1
  for i in countdown(name.len - 1, 0):
    if name[i] == '/':
      cut = i
      break
  let folder = if cut < 0: "" else: name[0 ..< cut]
  folders.mgetOrPut(folder, @[]).add name[cut + 1 .. ^1]

proc openArchive*(nativePath: string, prefix: string): bool =
  let wide = widen(nativePath)
  archive = createFileW(wide.p, genericRead, fileShareRead or fileShareDelete, nil, openExisting, fileAttributeNormal, nil)
  if archive == invalidHandle:
    archive = nil
    return false
  var size: int64
  discard getFileSizeEx(archive, size)
  let tailLen = int(min(size, 65557))
  var tail = newSeq[uint8](tailLen)
  if tailLen < 22 or not readAt(size - tailLen, addr tail[0], tailLen):
    return false
  var at = tailLen - 22
  while at >= 0 and u32(tail, at) != 0x06054b50:
    dec at
  if at < 0:
    return false
  let count = u16(tail, at + 10)
  let directorySize = int(u32(tail, at + 12))
  let directoryOffset = u32(tail, at + 16)
  var directory = newSeq[uint8](directorySize)
  if directorySize == 0 or not readAt(directoryOffset, addr directory[0], directorySize):
    return false
  var pos = 0
  for i in 0 ..< count:
    if pos + 46 > directorySize or u32(directory, pos) != 0x02014b50:
      return false
    let compression = u16(directory, pos + 10)
    let nameLen = u16(directory, pos + 28)
    var name = newString(nameLen)
    if nameLen != 0:
      copyMem(addr name[0], addr directory[pos + 46], nameLen)
    if name.len > prefix.len and name[0 ..< prefix.len] == prefix and name[^1] != '/':
      let short = name[prefix.len .. ^1]
      entries[short] = Entry(offset: u32(directory, pos + 42), packedSize: u32(directory, pos + 20),
        size: u32(directory, pos + 24), stored: compression == 0)
      addFolderEntry(short)
    pos += 46 + nameLen + u16(directory, pos + 30) + u16(directory, pos + 32)
  true

proc openAssetDirectory*(nativePath: string) =
  assetDirectory = nativePath

proc openAssetOverlay*(nativePath: string) =
  assetOverlay = nativePath

proc assetCount*(): int = entries.len

proc loadEntry(entry: Entry): pointer =
  var header: array[30, uint8]
  if not readAt(entry.offset, addr header[0], 30) or u32(header, 0) != 0x04034b50:
    return nil
  let dataOffset = entry.offset + 30 + u16(header, 26) + u16(header, 28)
  result = cmalloc(csize_t(max(entry.size, 1)))
  if entry.stored:
    if entry.size != 0 and not readAt(dataOffset, result, int(entry.size)):
      cfree(result)
      return nil
  else:
    let packed = cmalloc(csize_t(max(entry.packedSize, 1)))
    let ok = readAt(dataOffset, packed, int(entry.packedSize)) and rawInflate(packed, int(entry.packedSize), result, int(entry.size))
    cfree(packed)
    if not ok:
      cfree(result)
      return nil

proc loadFile(native: string, size: var int64): pointer =
  let wide = widen(native)
  let attributes = getFileAttributesW(wide.p)
  if attributes == invalidFileAttributes or (attributes and fileAttributeDirectory) != 0:
    return nil
  let handle = createFileW(wide.p, genericRead, fileShareRead or fileShareDelete, nil, openExisting, fileAttributeNormal, nil)
  if handle == invalidHandle:
    return nil
  discard getFileSizeEx(handle, size)
  result = cmalloc(csize_t(max(size, 1)))
  var done = 0'u32
  if size != 0 and (readFile(handle, result, uint32(size), addr done, nil) == 0 or int64(done) != size):
    cfree(result)
    result = nil
  discard closeHandle(handle)

proc nativeBelow(directory: string, name: string): string =
  result = directory
  if name.len != 0:
    result.add '\\'
    for c in name:
      result.add (if c == '/': '\\' else: c)

proc hookAssetOpen(manager: pointer, path: string, mode: int32): pointer {.nimcall, raises: [].} =
  let name = cleanName(path)
  var data: pointer
  var size: int64
  if assetOverlay.len != 0:
    data = loadFile(nativeBelow(assetOverlay, name), size)
  if data != nil:
    discard
  elif archive != nil:
    {.cast(raises: []).}:
      if name notin entries:
        return nil
      let entry = entries[name]
      data = loadEntry(entry)
      size = entry.size
  elif assetDirectory.len != 0:
    var native = assetDirectory & "\\"
    for c in name:
      native.add (if c == '/': '\\' else: c)
    data = loadFile(native, size)
  if data == nil:
    return nil
  let asset = cast[ptr AssetRec](ccalloc(1, csize_t(sizeof(AssetRec))))
  asset.data = data
  asset.size = size
  inc assetsOpened
  assetBytes += size
  asset

proc hookAssetClose(asset: pointer) {.nimcall, raises: [].} =
  let a = cast[ptr AssetRec](asset)
  if a != nil:
    cfree(a.data)
    cfree(a)

proc hookAssetRead(asset: pointer, dst: pointer, count: uint32): int32 {.nimcall, raises: [].} =
  let a = cast[ptr AssetRec](asset)
  let n = min(int64(count), a.size - a.position)
  if n <= 0:
    return 0
  copyMem(dst, cast[pointer](cast[uint](a.data) + uint(a.position)), int(n))
  a.position += n
  int32(n)

proc hookAssetSeek64(asset: pointer, offset: int64, origin: int32): int64 {.nimcall, raises: [].} =
  let a = cast[ptr AssetRec](asset)
  let target =
    case origin
    of 0: offset
    of 1: a.position + offset
    of 2: a.size + offset
    else: -1'i64
  if target < 0 or target > a.size:
    return -1
  a.position = target
  target

proc listDirectory(native: string): seq[string] =
  let pattern = widen(native & "\\*")
  var data: FindData
  let handle = findFirstFileW(pattern.p, data)
  if handle == invalidHandle:
    return
  while true:
    if (data.attributes and fileAttributeDirectory) == 0:
      result.add narrowZ(addr data.fileName[0])
    if findNextFileW(handle, data) == 0:
      break
  discard findClose(handle)

proc hookAssetOpenDir(manager: pointer, path: string): pointer {.nimcall, raises: [].} =
  let name = cleanName(path)
  let dir = create(AssetDirRec)
  if archive != nil:
    {.cast(raises: []).}:
      dir.names = folders.getOrDefault(name)
  elif assetDirectory.len != 0:
    var native = assetDirectory
    if name.len != 0:
      native.add '\\'
      for c in name:
        native.add (if c == '/': '\\' else: c)
    dir.names = listDirectory(native)
  if assetOverlay.len != 0:
    for extra in listDirectory(nativeBelow(assetOverlay, name)):
      if extra notin dir.names:
        dir.names.add extra
  dir

proc hookAssetDirNextFileName(dir: pointer, name: var string): bool {.nimcall, raises: [].} =
  let d = cast[ptr AssetDirRec](dir)
  if d == nil or d.next >= d.names.len:
    return false
  name = d.names[d.next]
  inc d.next
  true

proc hookAssetDirClose(dir: pointer) {.nimcall, raises: [].} =
  let d = cast[ptr AssetDirRec](dir)
  if d != nil:
    reset(d[])
    dealloc(d)

proc installAssetHooks*() =
  nbAssetManagerOfActivityHook = proc (activity: pointer): pointer {.nimcall, raises: [].} = activity
  nbAssetOpenHook = hookAssetOpen
  nbAssetCloseHook = hookAssetClose
  nbAssetGetLengthHook = proc (asset: pointer): int32 {.nimcall, raises: [].} = int32(cast[ptr AssetRec](asset).size)
  nbAssetGetBufferHook = proc (asset: pointer): pointer {.nimcall, raises: [].} = cast[ptr AssetRec](asset).data
  nbAssetReadHook = hookAssetRead
  nbAssetSeek64Hook = hookAssetSeek64
  nbAssetGetLength64Hook = proc (asset: pointer): int64 {.nimcall, raises: [].} = cast[ptr AssetRec](asset).size
  nbAssetGetRemainingLength64Hook = proc (asset: pointer): int64 {.nimcall, raises: [].} =
    let a = cast[ptr AssetRec](asset)
    a.size - a.position
  nbAssetOpenDirHook = hookAssetOpenDir
  nbAssetDirNextFileNameHook = hookAssetDirNextFileName
  nbAssetDirCloseHook = hookAssetDirClose
