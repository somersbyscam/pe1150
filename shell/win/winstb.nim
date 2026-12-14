import ../sound/vendorpath
import winbase

const vendor = vendorDir("stb")
{.passC: "-I\"" & vendor & "\"".}
{.compile: vendor & "/stb_impl.c".}

type
  StbWriteFunc* = proc (context: pointer, data: pointer, size: cint) {.cdecl, raises: [].}

proc stbi_load_from_file*(file: ptr CFile, x, y, comp: ptr cint, reqComp: cint): pointer {.importc, cdecl, raises: [].}
proc stbi_load_from_memory*(buffer: pointer, len: cint, x, y, comp: ptr cint, reqComp: cint): pointer {.importc, cdecl, raises: [].}
proc stbi_image_free*(data: pointer) {.importc, cdecl, raises: [].}
proc stbi_failure_reason*(): cstring {.importc, cdecl, raises: [].}
proc stbir_resize_region*(input: pointer, inputW, inputH, inputStride: cint, output: pointer, outputW, outputH, outputStride: cint,
  datatype, channels, alphaChannel, flags, edgeH, edgeV, filterH, filterV, space: cint, allocContext: pointer,
  s0, t0, s1, t1: cfloat): cint {.importc, cdecl, raises: [].}
proc stbi_write_png_to_mem*(pixels: pointer, stride, x, y, n: cint, outLen: ptr cint): pointer {.importc, cdecl, raises: [].}
proc stbi_write_jpg_to_func*(fn: StbWriteFunc, context: pointer, x, y, comp: cint, data: pointer, quality: cint): cint {.importc, cdecl, raises: [].}

proc writePng*(nativePath: string, width, height: int, rgba: openArray[uint8], channels = 4): bool {.raises: [].} =
  if width <= 0 or height <= 0 or rgba.len < width * height * channels:
    return false
  var size: cint
  let data = stbi_write_png_to_mem(unsafeAddr rgba[0], cint(width * channels), cint(width), cint(height), cint(channels), addr size)
  if data == nil:
    return false
  let path = widen(nativePath)
  let mode = widen("wb")
  let file = wfopen(path.p, mode.p)
  if file != nil:
    result = cfwrite(data, 1, csize_t(size), file) == csize_t(size)
    discard cfclose(file)
  cfree(data)
