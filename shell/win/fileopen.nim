import std/[os, strutils]
import winbase

{.passL: "-lshell32 -ladvapi32 -luser32".}

const
  currentUser = cast[Handle](-2147483647)
  classesRoot = cast[Handle](-2147483648)
  classes = "Software\\Classes\\"
  capabilities = "Software\\Synonim\\Capabilities"
  choices = "Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\FileExts\\"
  registryString = 1'u32
  stringOnly = 2'u32
  associationsChanged = 0x08000000'i32
  importMessage* = 0x004a'u32
  importTag = 0x53494d50'u
  receiver = "Synonim.Import.1"
  gameWindowClass* = "synonim"

type ImportData = object
  tag: uint
  size: uint32
  data: pointer

proc createMutex(attributes: pointer, owned: WinBool, name: ptr uint16): Handle {.importc: "CreateMutexW", stdcall.}
proc releaseMutex(lock: Handle): WinBool {.importc: "ReleaseMutex", stdcall.}
proc findWindow(parent, after: Handle, className, name: ptr uint16): Handle {.importc: "FindWindowExW", stdcall.}
proc setProperty(window: Handle, key: cstring, value: Handle): WinBool {.importc: "SetPropA", stdcall.}
proc getProperty(window: Handle, key: cstring): Handle {.importc: "GetPropA", stdcall.}
proc removeProperty(window: Handle, key: cstring): Handle {.importc: "RemovePropA", stdcall.}
proc sendTimeout(window: Handle, msg: uint32, sender: uint, data: ptr ImportData,
                 flags, timeout: uint32, reply: var uint): int {.importc: "SendMessageTimeoutW", stdcall.}
proc isMinimized(window: Handle): WinBool {.importc: "IsIconic", stdcall.}
proc showAsync(window: Handle, mode: int32): WinBool {.importc: "ShowWindowAsync", stdcall.}
proc foreground(window: Handle): WinBool {.importc: "SetForegroundWindow", stdcall.}

proc acceptDrops*(window: Handle, accept: WinBool) {.importc: "DragAcceptFiles", stdcall.}
proc queryFile(drop: Handle, index: uint32, buffer: ptr uint16, size: uint32): uint32
  {.importc: "DragQueryFileW", stdcall.}
proc finishDrop(drop: Handle) {.importc: "DragFinish", stdcall.}
proc readValue(root: Handle, key, name: ptr uint16, flags: uint32, kind: ptr uint32,
               data: pointer, size: var uint32): int32 {.importc: "RegGetValueW", stdcall.}
proc writeValue(root: Handle, key, name: ptr uint16, kind: uint32, data: pointer,
                size: uint32): int32 {.importc: "RegSetKeyValueW", stdcall.}
proc notifyShell(event: int32, flags: uint32, item, other: pointer)
  {.importc: "SHChangeNotify", stdcall.}

var drops: seq[string]

# serialize the first launch when explorer opens several files
proc beginStartup*(): Handle =
  let name = widen("Local\\Synonim.Import.Startup")
  result = createMutex(nil, 0, name.p)
  if result != nil and waitForSingleObject(result, 15000) notin [0'u32, 0x80'u32]:
    discard closeHandle(result)
    raise newException(IOError, "timed out waiting for game startup")

proc endStartup*(lock: var Handle) =
  if lock != nil:
    discard releaseMutex(lock)
    discard closeHandle(lock)
    lock = nil

proc listenForImports*(window: Handle) =
  discard setProperty(window, receiver, cast[Handle](1))

proc stopImports*(window: Handle) =
  discard removeProperty(window, receiver)

proc forwardImports*(paths: seq[string]): bool =
  if paths.len == 0: return false
  let name = widen(gameWindowClass)
  var window: Handle
  while true:
    window = findWindow(nil, window, name.p, nil)
    if window == nil: return false
    if getProperty(window, receiver) != nil: break
  let text = paths.join("\0")
  var packet = ImportData(tag: importTag, size: uint32(text.len), data: unsafeAddr text[0])
  var reply: uint
  if sendTimeout(window, importMessage, 0, addr packet, 0x22, 15000, reply) == 0 or reply != 1:
    raise newException(IOError, "the running game did not accept the import")
  if isMinimized(window) != 0:
    discard showAsync(window, 9)
  discard foreground(window)
  true

proc receiveImports*(value: int): int =
  let packet = cast[ptr ImportData](value)
  if packet == nil or packet.tag != importTag or packet.data == nil or packet.size notin 1'u32 .. 131072'u32:
    return 0
  var text = newString(int(packet.size))
  copyMem(addr text[0], packet.data, text.len)
  let paths = text.split('\0')
  for path in paths:
    if not isAbsolute(path): return 0
  drops.add paths
  1

proc receiveDrop*(drop: Handle) =
  defer: finishDrop(drop)
  for index in 0'u32 ..< queryFile(drop, high(uint32), nil, 0):
    let length = queryFile(drop, index, nil, 0)
    if length == 0:
      continue
    var buffer = newSeq[uint16](int(length) + 1)
    if queryFile(drop, index, addr buffer[0], length + 1) == length:
      drops.add narrow(addr buffer[0], int(length))

proc takeDrops*(): seq[string] =
  move(drops)

proc unassigned(root: Handle, path, name: string): bool =
  let key = widen(path)
  let field = widen(name)
  var size: uint32
  let status = readValue(root, key.p, field.p, stringOnly, nil, nil, size)
  status in [2'i32, 3'i32] or (status == 0 and size <= 2)

proc ensureValue(path, name, value: string, changed: var bool): bool =
  let key = widen(path)
  let field = widen(name)
  let desired = widen(value)
  let bytes = uint32(desired.data.len * sizeof(uint16))
  var buffer = newSeq[uint16](desired.data.len)
  var size = bytes
  if readValue(currentUser, key.p, field.p, stringOnly, nil, addr buffer[0], size) == 0 and
      size == bytes and buffer == desired.data:
    return true
  if writeValue(currentUser, key.p, field.p, registryString, desired.p, bytes) == 0:
    changed = true
    return true

proc registerImports*(exe: string, title = "synonim") =
  var changed = false
  let command = "\"" & exe & "\" --import \"%1\""
  let icon = "\"" & exe & "\",0"
  template put(path, name, value: string) =
    discard ensureValue(path, name, value, changed)

  for ext in [".mcpack", ".mcworld", ".mcaddon", ".mctemplate"]:
    let id = "Synonim" & ext
    let key = classes & id
    if not ensureValue(key & "\\shell\\open\\command", "", command, changed):
      continue
    put(key, "", title & " " & ext)
    put(key & "\\DefaultIcon", "", icon)
    put(classes & ext & "\\OpenWithProgids", id, "")
    put(capabilities & "\\FileAssociations", ext, id)
    if unassigned(classesRoot, ext, "") and unassigned(currentUser, choices & ext & "\\UserChoice", "ProgId"):
      put(classes & ext, "", id)
  put(capabilities, "ApplicationName", title)
  put(capabilities, "ApplicationDescription", title & " content importer")
  put(capabilities, "ApplicationIcon", icon)
  put("Software\\RegisteredApplications", "Synonim", capabilities)
  if changed:
    notifyShell(associationsChanged, 0, nil, nil)
