import api, files
import ../sound/vendorpath

const minizip = vendorDir("zlib") & "/minizip/"
{.passC: "-DUSE_FILE32API".}
{.passL: "-lz".}
{.compile: minizip & "ioapi.c".}
{.compile: minizip & "unzip.c".}
{.compile: minizip & "zip.c".}

type
  ZipMetadata = object
    sec, minute, hour, day, month, year: cuint
    dosDate, internalFa, externalFa: culong
  CZStream = object
    nextIn: pointer
    availIn: cuint
    totalIn: culong
    nextOut: pointer
    availOut: cuint
    totalOut: culong
    msg: cstring
    state: pointer
    zalloc: pointer
    zfree: pointer
    opaque: pointer
    dataType: cint
    adler: culong
    reserved: culong

proc zlibVersion(): cstring {.importc, cdecl.}
proc deflateInit2u(strm: ptr CZStream, level, compressionMethod, windowBits, memLevel, strategy: cint, version: cstring, size: cint): cint {.importc: "deflateInit2_", cdecl.}
proc deflateInitu(strm: ptr CZStream, level: cint, version: cstring, size: cint): cint {.importc: "deflateInit_", cdecl.}
proc cDeflate(strm: ptr CZStream, flush: cint): cint {.importc: "deflate", cdecl.}
proc cDeflateEnd(strm: ptr CZStream): cint {.importc: "deflateEnd", cdecl.}
proc inflateInit2u(strm: ptr CZStream, windowBits: cint, version: cstring, size: cint): cint {.importc: "inflateInit2_", cdecl.}
proc inflateInitu(strm: ptr CZStream, version: cstring, size: cint): cint {.importc: "inflateInit_", cdecl.}
proc cInflate(strm: ptr CZStream, flush: cint): cint {.importc: "inflate", cdecl.}
proc cInflateEnd(strm: ptr CZStream): cint {.importc: "inflateEnd", cdecl.}
proc cCompressBound(sourceLen: culong): culong {.importc: "compressBound", cdecl.}
proc cGzopen(path: cstring, mode: cstring): pointer {.importc: "gzopen", cdecl.}
proc cGzwrite(file: pointer, buf: pointer, len: cuint): cint {.importc: "gzwrite", cdecl.}
proc cGzerror(file: pointer, errnum: ptr cint): cstring {.importc: "gzerror", cdecl.}
proc cGzclose(file: pointer): cint {.importc: "gzclose", cdecl.}

proc cUnzOpen(path: cstring): pointer {.importc: "unzOpen64", cdecl.}
proc cZipOpen(path: cstring, append: cint): pointer {.importc: "zipOpen64", cdecl.}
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
  strm.totalIn = uint32(z.totalIn)
  strm.nextOut = z.nextOut
  strm.availOut = z.availOut
  strm.totalOut = uint32(z.totalOut)
  strm.msg = cast[pointer](z.msg)
  strm.dataType = z.dataType
  strm.adler = uint32(z.adler)

proc attach(strm: var ZStream): ptr CZStream =
  result = createShared(CZStream)
  strm.state = result
  push(strm, result)

proc detach(strm: var ZStream, code: cint): int32 =
  if code != 0:
    deallocShared(strm.state)
    strm.state = nil
  else:
    pull(strm, lib(strm))
  code

proc finish(strm: var ZStream, code: cint): int32 =
  pull(strm, lib(strm))
  deallocShared(strm.state)
  strm.state = nil
  code

proc installZlibHooks*() =
  nbZlibDeflateInit2Hook = proc (strm: var ZStream, level: int32, compressionMethod: int32, windowBits: int32, memLevel: int32, strategy: int32): int32 {.nimcall, raises: [].} =
    let z = attach(strm)
    detach(strm, deflateInit2u(z, level, compressionMethod, windowBits, memLevel, strategy, zlibVersion(), cint(sizeof(CZStream))))
  nbZlibDeflateInitHook = proc (strm: var ZStream, level: int32): int32 {.nimcall, raises: [].} =
    let z = attach(strm)
    detach(strm, deflateInitu(z, level, zlibVersion(), cint(sizeof(CZStream))))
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
    detach(strm, inflateInit2u(z, windowBits, zlibVersion(), cint(sizeof(CZStream))))
  nbZlibInflateInitHook = proc (strm: var ZStream): int32 {.nimcall, raises: [].} =
    let z = attach(strm)
    detach(strm, inflateInitu(z, zlibVersion(), cint(sizeof(CZStream))))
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
    cGzopen(cstring(toNative(path)), cstring(mode))
  nbZlibGzwriteHook = proc (file: pointer, buf: pointer, len: uint32): int32 {.nimcall, raises: [].} =
    cGzwrite(file, buf, len)
  nbZlibGzerrorHook = proc (file: pointer, errnum: var int32) {.nimcall, raises: [].} =
    var code: cint
    discard cGzerror(file, addr code)
    errnum = code
  nbZlibGzcloseHook = proc (file: pointer): int32 {.nimcall, raises: [].} =
    cGzclose(file)

  let openZip = proc (path: string, fileFuncs: pointer): pointer {.nimcall, raises: [].} =
    cUnzOpen(cstring(toNative(path)))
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
    cZipOpen(cstring(toNative(path)), append)
  nbZipOpenNewFileInZip364Hook = proc (zip: pointer, name: string, info: ZipFileInfo, compressionMethod: int32, level: int32, raw: int32, windowBits: int32, memLevel: int32, strategy: int32, password: string, crcForCrypting: uint32, zip64: int32): int32 {.nimcall, raises: [].} =
    var copy = ZipMetadata(sec: cuint(info.sec), minute: cuint(info.min), hour: cuint(info.hour),
      day: cuint(info.mday), month: cuint(info.mon), year: cuint(info.year),
      dosDate: info.dosDate, internalFa: info.internalFa, externalFa: info.externalFa)
    cZipOpenNewFile(zip, cstring(name), addr copy, nil, 0, nil, 0, nil, compressionMethod, level, raw, windowBits,
      memLevel, strategy, (if password.len == 0: nil else: cstring(password)), culong(crcForCrypting), zip64)
  nbZipWriteInFileInZipHook = proc (zip: pointer, buf: pointer, len: uint32): int32 {.nimcall, raises: [].} =
    cZipWrite(zip, buf, len)
  nbZipCloseFileInZipHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cZipCloseFile(zip)
  nbZipCloseHook = proc (zip: pointer): int32 {.nimcall, raises: [].} = cZipClose(zip, nil)
