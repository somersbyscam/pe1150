import ../sound/vendorpath
import api
import winbase, winfile

const vendor = vendorDir("zlib")

{.passC: "-I\"" & vendor & "\"".}
{.compile: vendor & "/adler32.c".}
{.compile: vendor & "/compress.c".}
{.compile: vendor & "/crc32.c".}
{.compile: vendor & "/deflate.c".}
{.compile: vendor & "/gzclose.c".}
{.compile: vendor & "/gzlib.c".}
{.compile: vendor & "/gzread.c".}
{.compile: vendor & "/gzwrite.c".}
{.compile: vendor & "/inffast.c".}
{.compile: vendor & "/inflate.c".}
{.compile: vendor & "/inftrees.c".}
{.compile: vendor & "/trees.c".}
{.compile: vendor & "/uncompr.c".}
{.compile: vendor & "/zutil.c".}
{.compile: vendor & "/minizip/ioapi.c".}
{.compile: vendor & "/minizip/unzip.c".}
{.compile: vendor & "/minizip/zip.c".}

type
  CZStream* = object
    nextIn*: pointer
    availIn*: cuint
    totalIn*: culong
    nextOut*: pointer
    availOut*: cuint
    totalOut*: culong
    msg*: cstring
    state*: pointer
    zalloc*: pointer
    zfree*: pointer
    opaque*: pointer
    dataType*: cint
    adler*: culong
    reserved*: culong
  FileFuncs = array[8, pointer]

const
  zlibVersion = "1.2.8"

proc deflateInit2u(strm: ptr CZStream, level, compressionMethod, windowBits, memLevel, strategy: cint, version: cstring, size: cint): cint {.importc: "deflateInit2_", cdecl.}
proc deflateInitu(strm: ptr CZStream, level: cint, version: cstring, size: cint): cint {.importc: "deflateInit_", cdecl.}
proc cDeflate(strm: ptr CZStream, flush: cint): cint {.importc: "deflate", cdecl.}
proc cDeflateEnd(strm: ptr CZStream): cint {.importc: "deflateEnd", cdecl.}
proc inflateInit2u(strm: ptr CZStream, windowBits: cint, version: cstring, size: cint): cint {.importc: "inflateInit2_", cdecl.}
proc inflateInitu(strm: ptr CZStream, version: cstring, size: cint): cint {.importc: "inflateInit_", cdecl.}
proc cInflate(strm: ptr CZStream, flush: cint): cint {.importc: "inflate", cdecl.}
proc cInflateEnd(strm: ptr CZStream): cint {.importc: "inflateEnd", cdecl.}
proc cCompressBound(sourceLen: culong): culong {.importc: "compressBound", cdecl.}
proc gzopenW(path: ptr uint16, mode: cstring): pointer {.importc: "gzopen_w", cdecl.}
proc cGzwrite(file: pointer, buf: pointer, len: cuint): cint {.importc: "gzwrite", cdecl.}
proc cGzerror(file: pointer, errnum: ptr cint): cstring {.importc: "gzerror", cdecl.}
proc cGzclose(file: pointer): cint {.importc: "gzclose", cdecl.}

proc zipFileOpen(opaque: pointer, name: cstring, mode: cint): pointer {.cdecl.} =
  var text = ""
  if (mode and 3) == 1: text = "rb"
  elif (mode and 4) != 0: text = "r+b"
  elif (mode and 8) != 0: text = "wb"
  if text.len == 0 or name == nil:
    return nil
  openStream($name, text)

proc zipFileRead(opaque: pointer, stream: pointer, buf: pointer, size: culong): culong {.cdecl.} =
  culong(cfread(buf, 1, csize_t(size), cast[ptr CFile](stream)))

proc zipFileWrite(opaque: pointer, stream: pointer, buf: pointer, size: culong): culong {.cdecl.} =
  culong(cfwrite(buf, 1, csize_t(size), cast[ptr CFile](stream)))

proc zipFileTell(opaque: pointer, stream: pointer): uint64 {.cdecl.} =
  cast[uint64](cftell64(cast[ptr CFile](stream)))

proc zipFileSeek(opaque: pointer, stream: pointer, offset: uint64, origin: cint): clong {.cdecl.} =
  if cfseek64(cast[ptr CFile](stream), cast[int64](offset), origin) != 0: -1 else: 0

proc zipFileClose(opaque: pointer, stream: pointer): cint {.cdecl.} =
  cfclose(cast[ptr CFile](stream))

proc zipFileError(opaque: pointer, stream: pointer): cint {.cdecl.} =
  0

proc fillFileFuncs(funcs: ptr FileFuncs) =
  funcs[0] = cast[pointer](zipFileOpen)
  funcs[1] = cast[pointer](zipFileRead)
  funcs[2] = cast[pointer](zipFileWrite)
  funcs[3] = cast[pointer](zipFileTell)
  funcs[4] = cast[pointer](zipFileSeek)
  funcs[5] = cast[pointer](zipFileClose)
  funcs[6] = cast[pointer](zipFileError)
  funcs[7] = nil
proc cUnzOpen2(path: pointer, funcs: ptr FileFuncs): pointer {.importc: "unzOpen2_64", cdecl.}
proc cUnzLocateFile(zip: pointer, name: cstring, caseSensitivity: cint): cint {.importc: "unzLocateFile", cdecl.}
proc cUnzOpenCurrentFile(zip: pointer): cint {.importc: "unzOpenCurrentFile", cdecl.}
proc cUnzOpenCurrentFilePassword(zip: pointer, password: cstring): cint {.importc: "unzOpenCurrentFilePassword", cdecl.}
proc cUnzReadCurrentFile(zip: pointer, dst: pointer, size: cuint): cint {.importc: "unzReadCurrentFile", cdecl.}
proc cUnzCloseCurrentFile(zip: pointer): cint {.importc: "unzCloseCurrentFile", cdecl.}
proc cUnzClose(zip: pointer): cint {.importc: "unzClose", cdecl.}
proc cUnzGetGlobalInfo64(zip: pointer, info: pointer): cint {.importc: "unzGetGlobalInfo64", cdecl.}
proc cUnzGetCurrentFileInfo64(zip: pointer, info: pointer, name: cstring, nameSize: culong, extra: pointer, extraSize: culong, comment: cstring, commentSize: culong): cint {.importc: "unzGetCurrentFileInfo64", cdecl.}
proc cUnzGoToFirstFile(zip: pointer): cint {.importc: "unzGoToFirstFile", cdecl.}
proc cUnzGoToNextFile(zip: pointer): cint {.importc: "unzGoToNextFile", cdecl.}
proc cZipOpen2(path: pointer, append: cint, globalComment: pointer, funcs: ptr FileFuncs): pointer {.importc: "zipOpen2_64", cdecl.}
proc cZipOpenNewFile(zip: pointer, name: cstring, info: pointer, extraLocal: pointer, extraLocalSize: cuint, extraGlobal: pointer, extraGlobalSize: cuint, comment: cstring, compressionMethod, level, raw, windowBits, memLevel, strategy: cint, password: cstring, crcForCrypting: culong, zip64: cint): cint {.importc: "zipOpenNewFileInZip3_64", cdecl.}
proc cZipWrite(zip: pointer, buf: pointer, len: cuint): cint {.importc: "zipWriteInFileInZip", cdecl.}
proc cZipCloseFile(zip: pointer): cint {.importc: "zipCloseFileInZip", cdecl.}
proc cZipClose(zip: pointer, globalComment: cstring): cint {.importc: "zipClose", cdecl.}

proc lib(strm: var ZStream): ptr CZStream {.inline.} =
  cast[ptr CZStream](strm.state)

proc push(strm: var ZStream, z: ptr CZStream) {.inline.} =
  z.nextIn = strm.nextIn
  z.availIn = strm.availIn
  z.nextOut = strm.nextOut
  z.availOut = strm.availOut

proc pull(strm: var ZStream, z: ptr CZStream) {.inline.} =
  strm.nextIn = z.nextIn
  strm.availIn = z.availIn
  strm.totalIn = z.totalIn
  strm.nextOut = z.nextOut
  strm.availOut = z.availOut
  strm.totalOut = z.totalOut
  strm.msg = cast[pointer](z.msg)
  strm.dataType = z.dataType
  strm.adler = z.adler

proc attach(strm: var ZStream): ptr CZStream =
  result = cast[ptr CZStream](ccalloc(1, csize_t(sizeof(CZStream))))
  strm.state = result
  push(strm, result)

proc detach(strm: var ZStream, code: cint): int32 =
  if code != 0:
    cfree(strm.state)
    strm.state = nil
  else:
    pull(strm, lib(strm))
  code

proc finish(strm: var ZStream, code: cint): int32 =
  pull(strm, lib(strm))
  cfree(strm.state)
  strm.state = nil
  code

proc rawInflate*(src: pointer, srcLen: int, dst: pointer, dstLen: int): bool {.raises: [].} =
  var z: CZStream
  if inflateInit2u(addr z, -15, zlibVersion, cint(sizeof(CZStream))) != 0:
    return false
  z.nextIn = src
  z.availIn = cuint(srcLen)
  z.nextOut = dst
  z.availOut = cuint(dstLen)
  let code = cInflate(addr z, 4)
  let total = int(z.totalOut)
  discard cInflateEnd(addr z)
  code == 1 and total == dstLen

proc installZlibHooks*() =
  nbZlibDeflateInit2Hook = proc (strm: var ZStream, level: int32, compressionMethod: int32, windowBits: int32, memLevel: int32, strategy: int32): int32 {.nimcall, raises: [].} =
    let z = attach(strm)
    detach(strm, deflateInit2u(z, level, compressionMethod, windowBits, memLevel, strategy, zlibVersion, cint(sizeof(CZStream))))
  nbZlibDeflateInitHook = proc (strm: var ZStream, level: int32): int32 {.nimcall, raises: [].} =
    let z = attach(strm)
    detach(strm, deflateInitu(z, level, zlibVersion, cint(sizeof(CZStream))))
  nbZlibDeflateHook = proc (strm: var ZStream, flush: int32): int32 {.nimcall, raises: [].} =
    if strm.state == nil:
      return -2
    push(strm, lib(strm))
    result = cDeflate(lib(strm), flush)
    pull(strm, lib(strm))
  nbZlibDeflateEndHook = proc (strm: var ZStream): int32 {.nimcall, raises: [].} =
    if strm.state == nil:
      return -2
    finish(strm, cDeflateEnd(lib(strm)))
  nbZlibInflateInit2Hook = proc (strm: var ZStream, windowBits: int32): int32 {.nimcall, raises: [].} =
    let z = attach(strm)
    detach(strm, inflateInit2u(z, windowBits, zlibVersion, cint(sizeof(CZStream))))
  nbZlibInflateInitHook = proc (strm: var ZStream): int32 {.nimcall, raises: [].} =
    let z = attach(strm)
    detach(strm, inflateInitu(z, zlibVersion, cint(sizeof(CZStream))))
  nbZlibInflateHook = proc (strm: var ZStream, flush: int32): int32 {.nimcall, raises: [].} =
    if strm.state == nil:
      return -2
    push(strm, lib(strm))
    result = cInflate(lib(strm), flush)
    pull(strm, lib(strm))
  nbZlibInflateEndHook = proc (strm: var ZStream): int32 {.nimcall, raises: [].} =
    if strm.state == nil:
      return -2
    finish(strm, cInflateEnd(lib(strm)))
  nbZlibCompressBoundHook = proc (sourceLen: uint32): uint32 {.nimcall, raises: [].} =
    uint32(cCompressBound(culong(sourceLen)))
  nbZlibGzopenHook = proc (path: string, mode: string): pointer {.nimcall, raises: [].} =
    let wide = widen(toNative(path))
    gzopenW(wide.p, cstring(mode))
  nbZlibGzwriteHook = proc (file: pointer, buf: pointer, len: uint32): int32 {.nimcall, raises: [].} =
    cGzwrite(file, buf, len)
  nbZlibGzerrorHook = proc (file: pointer, errnum: var int32) {.nimcall, raises: [].} =
    var code: cint
    discard cGzerror(file, addr code)
    errnum = code
  nbZlibGzcloseHook = proc (file: pointer): int32 {.nimcall, raises: [].} =
    cGzclose(file)

  let openZip = proc (path: string, fileFuncs: pointer): pointer {.nimcall, raises: [].} =
    var funcs: FileFuncs
    fillFileFuncs(addr funcs)
    cUnzOpen2(cstring(path), addr funcs)
  nbUnzOpen64Hook = openZip
  nbUnzOpenHook = openZip
  nbUnzLocateFileHook = proc (zip: pointer, name: string, caseSensitivity: int32): int32 {.nimcall, raises: [].} =
    cUnzLocateFile(zip, cstring(name), caseSensitivity)
  nbUnzOpenCurrentFileHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cUnzOpenCurrentFile(zip)
  nbUnzOpenCurrentFilePasswordHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cUnzOpenCurrentFilePassword(zip, nil)
  nbUnzReadCurrentFileHook = proc (zip: pointer, dst: pointer, size: uint32): int32 {.nimcall, raises: [].} =
    cUnzReadCurrentFile(zip, dst, size)
  nbUnzCloseCurrentFileHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cUnzCloseCurrentFile(zip)
  nbUnzCloseHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cUnzClose(zip)
  nbUnzGetGlobalInfo64Hook = proc (zip: pointer, numberEntry: var uint64): int32 {.nimcall, raises: [].} =
    var info: array[4, uint64]
    result = cUnzGetGlobalInfo64(zip, addr info[0])
    numberEntry = info[0]
  nbUnzGetGlobalInfoHook = proc (zip: pointer, numberEntry: var uint32): int32 {.nimcall, raises: [].} =
    var info: array[4, uint64]
    result = cUnzGetGlobalInfo64(zip, addr info[0])
    numberEntry = uint32(info[0] and 0xffffffff'u64)
  let fileInfo = proc (zip: pointer, name: var string, nameBufSize: uint32): int32 {.nimcall, raises: [].} =
    var info: array[64, uint64]
    var buffer = newString(int(nameBufSize) + 1)
    result = cUnzGetCurrentFileInfo64(zip, addr info[0], cstring(buffer), culong(nameBufSize), nil, 0, nil, 0)
    name = $cstring(buffer)
  nbUnzGetCurrentFileInfo64Hook = fileInfo
  nbUnzGetCurrentFileInfoHook = fileInfo
  nbUnzGoToFirstFileHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cUnzGoToFirstFile(zip)
  nbUnzGoToNextFileHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cUnzGoToNextFile(zip)
  nbZipOpen64Hook = proc (path: string, append: int32): pointer {.nimcall, raises: [].} =
    var funcs: FileFuncs
    fillFileFuncs(addr funcs)
    cZipOpen2(cstring(path), append, nil, addr funcs)
  nbZipOpenNewFileInZip364Hook = proc (zip: pointer, name: string, info: ZipFileInfo, compressionMethod: int32, level: int32, raw: int32, windowBits: int32, memLevel: int32, strategy: int32, password: string, crcForCrypting: uint32, zip64: int32): int32 {.nimcall, raises: [].} =

    var copy = info
    cZipOpenNewFile(zip, cstring(name), addr copy, nil, 0, nil, 0, nil, compressionMethod, level, raw, windowBits,
      memLevel, strategy, (if password.len == 0: nil else: cstring(password)), culong(crcForCrypting), zip64)
  nbZipWriteInFileInZipHook = proc (zip: pointer, buf: pointer, len: uint32): int32 {.nimcall, raises: [].} =
    cZipWrite(zip, buf, len)
  nbZipCloseFileInZipHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cZipCloseFile(zip)
  nbZipCloseHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cZipClose(zip, nil)
