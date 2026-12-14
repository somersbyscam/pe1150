import winbase

type
  OpenFileNameW = object
    structSize: uint32
    owner: Handle
    instance: Handle
    filter: ptr uint16
    customFilter: ptr uint16
    maxCustomFilter: uint32
    filterIndex: uint32
    file: ptr uint16
    maxFile: uint32
    fileTitle: ptr uint16
    maxFileTitle: uint32
    initialDir: ptr uint16
    title: ptr uint16
    flags: uint32
    fileOffset: uint16
    fileExtension: uint16
    defaultExtension: ptr uint16
    customData: int
    hook: pointer
    templateName: ptr uint16
    reserved: pointer
    reserved2: uint32
    flagsEx: uint32
  FileKind* = tuple[extension, description: string]

const
  ofnOverwritePrompt = 0x2'u32
  ofnHideReadOnly = 0x4'u32
  ofnNoChangeDir = 0x8'u32
  ofnPathMustExist = 0x800'u32
  ofnFileMustExist = 0x1000'u32
  ofnExplorer = 0x80000'u32

type DialogProc = proc (ofn: var OpenFileNameW): WinBool {.stdcall, raises: [].}

proc dialogProc(name: cstring): DialogProc =
  let library = loadLibraryA("comdlg32.dll")
  if library != nil:
    result = cast[DialogProc](getProcAddress(library, name))

proc bare(extension: string): string =
  if extension.len != 0 and extension[0] == '.': extension.substr(1) else: extension

proc filterText*(kinds: openArray[FileKind]): string =
  for kind in kinds:
    let pattern = "*." & bare(kind.extension)
    result.add (if kind.description.len != 0: kind.description & " (" & pattern & ")" else: pattern)
    result.add '\0'
    result.add pattern
    result.add '\0'
  if kinds.len == 0:
    result.add "*.*"
    result.add '\0'
    result.add "*.*"
    result.add '\0'

proc withExtension*(name: string, extension: string): string =
  let wanted = "." & bare(extension)
  if wanted.len == 1 or (name.len >= wanted.len and name.substr(name.len - wanted.len) == wanted): name else: name & wanted

proc fileDialog*(owner: Handle, save: bool, title: string, kinds: openArray[FileKind], defaultKind: int,
    defaultName: string): string =

  var buffer = newSeq[uint16](1024)
  let extension = if defaultKind >= 0 and defaultKind < kinds.len: bare(kinds[defaultKind].extension) else: ""
  if save and defaultName.len != 0:
    let name = widen(withExtension(defaultName, extension))
    var i = 0
    while i < buffer.len - 1 and cast[ptr UncheckedArray[uint16]](name.p)[i] != 0:
      buffer[i] = cast[ptr UncheckedArray[uint16]](name.p)[i]
      inc i
  let filter = widen(filterText(kinds))
  let caption = widen(title)
  let defaultExtension = widen(extension)
  var ofn = OpenFileNameW(structSize: uint32(sizeof(OpenFileNameW)), owner: owner, filter: filter.p,
    filterIndex: uint32(max(defaultKind, 0) + 1), file: addr buffer[0], maxFile: uint32(buffer.len),
    title: (if title.len != 0: caption.p else: nil), defaultExtension: (if extension.len != 0: defaultExtension.p else: nil))
  if save:
    ofn.flags = ofnExplorer or ofnOverwritePrompt or ofnPathMustExist or ofnNoChangeDir or ofnHideReadOnly
    let show = dialogProc("GetSaveFileNameW")
    if show == nil or show(ofn) == 0:
      return ""
  else:
    ofn.flags = ofnExplorer or ofnFileMustExist or ofnPathMustExist or ofnNoChangeDir or ofnHideReadOnly
    let show = dialogProc("GetOpenFileNameW")
    if show == nil or show(ofn) == 0:
      return ""
  narrowZ(addr buffer[0])
