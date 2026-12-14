import api, fd
import ../sound/vendorpath

{.compile: vendorDir("stb") & "/stb_impl.c".}

type
  StbWriteFunc = proc (context: pointer, data: pointer, size: cint) {.cdecl, raises: [].}

proc stbi_load_from_file(file: pointer, x, y, comp: ptr cint, reqComp: cint): pointer {.importc, cdecl, raises: [].}
proc stbi_load_from_memory(buffer: pointer, len: cint, x, y, comp: ptr cint, reqComp: cint): pointer {.importc, cdecl, raises: [].}
proc stbi_image_free(data: pointer) {.importc, cdecl, raises: [].}
proc stbir_resize_region(input: pointer, inputW, inputH, inputStride: cint, output: pointer, outputW, outputH, outputStride: cint,
  datatype, channels, alphaChannel, flags, edgeH, edgeV, filterH, filterV, space: cint, allocContext: pointer,
  s0, t0, s1, t1: cfloat): cint {.importc, cdecl, raises: [].}
proc stbi_write_jpg_to_func(fn: StbWriteFunc, context: pointer, x, y, comp: cint, data: pointer, quality: cint): cint {.importc, cdecl, raises: [].}

type
  JpegState = ref object
    file: ptr CFile
    quality: int32
    rows: seq[uint8]
    count: uint32

var
  jpegStates {.threadvar.}: seq[JpegState]
  jpegError: array[8, int]

proc stateOf(cinfo: var JpegCompress): JpegState =
  for s in jpegStates:
    if cast[pointer](s) == cinfo.state:
      return s

proc jpegSink(context: pointer, data: pointer, size: cint) {.cdecl, raises: [].} =
  discard cfwrite(data, 1, csize_t(size), cast[ptr CFile](context))

proc installImageHooks*() =
  nbStbiLoadFromFileHook = proc (file: ptr SFILE, x: var int32, y: var int32, comp: var int32, reqComp: int32): pointer {.nimcall, raises: [].} =
    var w, h, c: cint
    result = stbi_load_from_file(file, addr w, addr h, addr c, cint(reqComp))
    x = w
    y = h
    comp = c
  nbStbiLoadFromMemoryHook = proc (buffer: pointer, len: int32, x: var int32, y: var int32, comp: var int32, reqComp: int32): pointer {.nimcall, raises: [].} =
    var w, h, c: cint
    result = stbi_load_from_memory(buffer, cint(len), addr w, addr h, addr c, cint(reqComp))
    x = w
    y = h
    comp = c
  nbImageFreeHook = proc (buffer: pointer) {.nimcall, raises: [].} =
    stbi_image_free(buffer)
  nbStbirResizeHook = proc (input: pointer, inputW: int32, inputH: int32, inputStride: int32, output: pointer, outputW: int32, outputH: int32, outputStride: int32, s0: float32, t0: float32, s1: float32, t1: float32, channels: int32, alphaChannel: int32, flags: int32, dataType: int32, hFilter: int32, vFilter: int32, edgeH: int32, edgeV: int32, colorSpace: int32): int32 {.nimcall, raises: [].} =
    stbir_resize_region(input, inputW, inputH, inputStride, output, outputW, outputH, outputStride, dataType, channels,
      alphaChannel, flags, edgeH, edgeV, hFilter, vFilter, colorSpace, nil, s0, t0, s1, t1)
  nbJpegStdErrorHook = proc (): pointer {.nimcall, raises: [].} =
    addr jpegError[0]
  nbJpegCreateCompressHook = proc (cinfo: var JpegCompress) {.nimcall, raises: [].} =
    let state = JpegState(quality: 75)
    jpegStates.add state
    cinfo.state = cast[pointer](state)
    cinfo.nextScanline = 0
  nbJpegStdioDestHook = proc (cinfo: var JpegCompress, file: ptr SFILE) {.nimcall, raises: [].} =
    let state = stateOf(cinfo)
    if state != nil:
      state.file = cast[ptr CFile](file)
  nbJpegSetDefaultsHook = proc (cinfo: var JpegCompress) {.nimcall, raises: [].} =
    discard
  nbJpegSetQualityHook = proc (cinfo: var JpegCompress, quality: int32, forceBaseline: int32) {.nimcall, raises: [].} =
    let state = stateOf(cinfo)
    if state != nil:
      state.quality = quality
  nbJpegStartCompressHook = proc (cinfo: var JpegCompress, writeAllTables: int32) {.nimcall, raises: [].} =
    let state = stateOf(cinfo)
    if state != nil:
      state.rows.setLen(0)
      state.count = 0
    cinfo.nextScanline = 0
  nbJpegWriteScanlinesHook = proc (cinfo: var JpegCompress, row: pointer, count: uint32): uint32 {.nimcall, raises: [].} =
    let state = stateOf(cinfo)
    let stride = int(cinfo.imageWidth) * int(cinfo.inputComponents)
    if state != nil and row != nil and stride > 0:
      let start = state.rows.len
      state.rows.setLen(start + stride)
      copyMem(addr state.rows[start], row, stride)
      inc state.count
    inc cinfo.nextScanline
    1
  nbJpegFinishCompressHook = proc (cinfo: var JpegCompress) {.nimcall, raises: [].} =
    let state = stateOf(cinfo)
    if state != nil and state.file != nil and state.count > 0:
      discard stbi_write_jpg_to_func(jpegSink, state.file, cint(cinfo.imageWidth), cint(state.count),
        cint(cinfo.inputComponents), addr state.rows[0], cint(state.quality))
      discard cfflush(state.file)
  nbJpegDestroyCompressHook = proc (cinfo: var JpegCompress) {.nimcall, raises: [].} =
    for i in 0 ..< jpegStates.len:
      if cast[pointer](jpegStates[i]) == cinfo.state:
        jpegStates.del(i)
        break
    cinfo.state = nil

  nbJheadReadJpegFileHook = proc (state: var JheadState, path: string, readMode: int32): bool {.nimcall, raises: [].} =
    false
  nbJheadWriteJpegFileHook = proc (state: var JheadState, path: string): bool {.nimcall, raises: [].} =
    false
