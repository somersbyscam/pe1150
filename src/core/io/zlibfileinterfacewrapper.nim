import api

proc zlibFileOpen(opaque: pointer, filename: cstring, mode: int32): pointer {.cdecl, raises: [].} =
  var modeText = ""
  if (mode and 3) == 1:
    modeText = "rb"
  elif (mode and 4) != 0:
    modeText = "r+b"
  elif (mode and 8) != 0:
    modeText = "wb"
  else:
    return nil
  if filename == nil:
    return nil
  cast[ptr FileInterface](opaque)[].fopen($filename, modeText)

proc zlibFileRead(opaque: pointer, stream: pointer, buf: pointer, size: uint32): uint32 {.cdecl, raises: [].} =
  cast[ptr FileInterface](opaque)[].fread(buf, 1, size, stream)

proc zlibFileWrite(opaque: pointer, stream: pointer, buf: pointer, size: uint32): uint32 {.cdecl, raises: [].} =
  cast[ptr FileInterface](opaque)[].fwrite(buf, 1, size, stream)

proc zlibFileTell(opaque: pointer, stream: pointer): int64 {.cdecl, raises: [].} =
  cast[ptr FileInterface](opaque)[].ftell(stream)

proc zlibFileSeek(opaque: pointer, stream: pointer, offset: int64, origin: uint32): int32 {.cdecl, raises: [].} =
  if origin > 2:
    return -1
  cast[ptr FileInterface](opaque)[].fseek(stream, offset, int32(origin))

proc zlibFileClose(opaque: pointer, stream: pointer): int32 {.cdecl, raises: [].} =
  cast[ptr FileInterface](opaque)[].fclose(stream)

proc zlibFileError(opaque: pointer, stream: pointer): int32 {.cdecl, raises: [].} =
  0

proc construct(self: var ZlibFileInterfaceWrapper, fileInterface: FileInterface) {.impl: "zlibfileinterfacewrapper_construct".} =
  self.zipFunctions = nil
  self.fileInterface = fileInterface
  if fileInterface != nil:
    let funcs = create(ZlibFileFuncDef)
    self.zipFunctions = funcs
    funcs.zopen64File = cast[pointer](zlibFileOpen)
    funcs.zreadFile = cast[pointer](zlibFileRead)
    funcs.zwriteFile = cast[pointer](zlibFileWrite)
    funcs.ztell64File = cast[pointer](zlibFileTell)
    funcs.zseek64File = cast[pointer](zlibFileSeek)
    funcs.zcloseFile = cast[pointer](zlibFileClose)
    funcs.zerrorFile = cast[pointer](zlibFileError)
    let slot = create(FileInterface)
    slot[] = fileInterface
    funcs.opaque = slot

proc getZipFunctions(self: ZlibFileInterfaceWrapper): pointer {.impl: "zlibfileinterfacewrapper_getZipFunctions".} =
  self.zipFunctions
