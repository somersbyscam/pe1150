import system/ansi_c
import mixer, vendorpath

const vendor = vendorDir("stb")
{.passC: "-I\"" & vendor & "\"".}
{.compile: vendor & "/stb_vorbis_impl.c".}

type
  Vorbis = distinct pointer
  StreamLoader* = proc (path: cstring, limit: int, size: var int): pointer {.nimcall, gcsafe, raises: [].}

  StreamKind = enum
    stOgg, stWave, stBank

  Stream = object
    loader: StreamLoader
    path: cstring
    kind: StreamKind
    info: SampleInfo
    data: Bytes
    size: int
    vorbis: Vorbis
    at: int64
    cacheBlock: int32
    cache: array[fsbMaxChannels, array[fadpcmBlockFrames, int16]]

proc stb_vorbis_open_memory(data: pointer, len: cint, error: ptr cint, alloc: pointer): Vorbis {.importc, cdecl, gcsafe, raises: [].}
proc stb_vorbis_open_pushdata(data: pointer, len: cint, used: ptr cint, error: ptr cint, alloc: pointer): Vorbis {.importc, cdecl, gcsafe, raises: [].}
proc stb_vorbis_close(f: Vorbis) {.importc, cdecl, gcsafe, raises: [].}
proc stb_vorbis_seek_start(f: Vorbis): cint {.importc, cdecl, gcsafe, raises: [].}
proc stb_vorbis_stream_length_in_samples(f: Vorbis): cuint {.importc, cdecl, gcsafe, raises: [].}
proc stb_vorbis_get_samples_float_interleaved(f: Vorbis, channels: cint, buffer: pointer, floats: cint): cint {.importc, cdecl, gcsafe, raises: [].}
proc stb_vorbis_decode_memory(data: pointer, len: cint, channels, rate: ptr cint, output: ptr ptr UncheckedArray[int16]): cint {.importc, cdecl, gcsafe, raises: [].}
proc nb_vorbis_format(f: Vorbis, channels, rate: ptr cint): cint {.importc, cdecl, gcsafe, raises: [].}

{.push stackTrace: off, raises: [].}

const headBytes = 256 * 1024

proc vorbisInfo(f: Vorbis, info: var SampleInfo) =
  var channels, rate: cint
  discard nb_vorbis_format(f, addr channels, addr rate)
  info.codec = scStream
  info.channels = min(int32(channels), int32(fsbMaxChannels))
  info.rate = int32(rate)

proc probe(data: Bytes, size: int, whole: bool, kind: var StreamKind, info: var SampleInfo): bool =
  if isOgg(data, size):
    kind = stOgg
    var used, error: cint
    var f = if whole: stb_vorbis_open_memory(data, cint(size), addr error, nil)
            else: stb_vorbis_open_pushdata(data, cint(size), addr used, addr error, nil)
    if pointer(f) == nil:
      return false
    vorbisInfo(f, info)
    info.frames = if whole: int32(stb_vorbis_stream_length_in_samples(f)) else: 0
    stb_vorbis_close(f)
    return info.channels >= 1 and info.rate > 0
  if not whole:
    return false
  if isWave(data, size):
    kind = stWave
    return waveParse(data, size, info) == 1
  if isFsb5(data, size):
    kind = stBank
    var infos: array[1, SampleInfo]
    if fsbParse(data, size, infos) < 1:
      return false
    info = infos[0]
    return true
  false

proc streamOpen(user: pointer): bool {.cdecl, gcsafe.} =
  let s = cast[ptr Stream](user)
  if s.data != nil:
    return true
  var size = 0
  let data = cast[Bytes](s.loader(s.path, -1, size))
  if data == nil:
    return false
  var kind: StreamKind
  var info: SampleInfo
  if not probe(data, size, true, kind, info) or kind != s.kind:
    c_free(data)
    return false
  if kind == stOgg:
    var error: cint
    s.vorbis = stb_vorbis_open_memory(data, cint(size), addr error, nil)
    if pointer(s.vorbis) == nil:
      c_free(data)
      return false
  else:
    s.info = info
  s.data = data
  s.size = size
  s.at = 0
  s.cacheBlock = -1
  true

proc streamRead(user: pointer, dst: ptr UncheckedArray[float32], frames: int32): int32 {.cdecl, gcsafe.} =
  let s = cast[ptr Stream](user)
  if s.data == nil:
    return 0
  let channels = int(s.info.channels)
  if s.kind == stOgg:
    return int32(stb_vorbis_get_samples_float_interleaved(s.vorbis, cint(channels), dst, cint(int(frames) * channels)))
  let count = int(min(int64(frames), int64(s.info.frames) - s.at))
  if count <= 0:
    return 0
  let body = cast[Bytes](addr s.data[int(s.info.dataOffset)])
  if s.info.codec == scFadpcm:
    var written = 0
    while written < count:
      let index = int32((s.at + written) div fadpcmBlockFrames)
      if s.cacheBlock != index:
        for c in 0 ..< channels:
          fadpcmDecodeBlock(cast[Bytes](addr body[(int(index) * channels + c) * fadpcmBlockBytes]), cast[ptr UncheckedArray[int16]](addr s.cache[c][0]))
        s.cacheBlock = index
      let inside = int((s.at + written) mod fadpcmBlockFrames)
      let run = min(count - written, fadpcmBlockFrames - inside)
      for c in 0 ..< channels:
        for i in 0 ..< run:
          dst[(written + i) * channels + c] = float32(s.cache[c][inside + i]) * (1'f32 / 32768'f32)
      written += run
  else:
    pcmRead(s.info, body, int(s.at), count, dst)
  s.at += count
  int32(count)

proc streamRewind(user: pointer) {.cdecl, gcsafe.} =
  let s = cast[ptr Stream](user)
  s.at = 0
  if pointer(s.vorbis) != nil:
    discard stb_vorbis_seek_start(s.vorbis)

proc streamClose(user: pointer) {.cdecl, gcsafe.} =
  let s = cast[ptr Stream](user)
  if pointer(s.vorbis) != nil:
    stb_vorbis_close(s.vorbis)
    s.vorbis = Vorbis(nil)
  if s.data != nil:
    c_free(s.data)
    s.data = nil
    s.size = 0

proc streamRelease(user: pointer) {.cdecl, gcsafe.} =
  let s = cast[ptr Stream](user)
  streamClose(user)
  c_free(cast[pointer](s.path))
  c_free(s)

proc streamCreate*(m: ptr Mixer, loader: StreamLoader, path: cstring, mode: uint32, sound: var ptr Sound, kindName: var cstring): int32 =
  sound = nil
  var size = 0
  var data = cast[Bytes](loader(path, headBytes, size))
  if data == nil:
    return resFileNotFound
  var kind: StreamKind
  var info: SampleInfo
  var known = probe(data, size, false, kind, info)
  if not known and (size >= headBytes or not isOgg(data, size)):

    c_free(data)
    data = cast[Bytes](loader(path, -1, size))
    if data == nil:
      return resFileNotFound
    known = probe(data, size, true, kind, info)
  c_free(data)
  if not known:
    return resFormat
  let s = cast[ptr Stream](c_malloc(csize_t(sizeof(Stream))))
  if s == nil:
    return resMemory
  zeroMem(s, sizeof(Stream))
  let length = path.len
  s.path = cast[cstring](c_malloc(csize_t(length + 1)))
  if s.path == nil:
    c_free(s)
    return resMemory
  copyMem(s.path, path, length + 1)
  s.loader = loader
  s.kind = kind
  s.info = info
  kindName = (case kind
    of stOgg: cstring"ogg"
    of stWave: cstring"wav"
    of stBank: cstring"fsb")
  let ops = StreamOps(open: streamOpen, read: streamRead, rewind: streamRewind, close: streamClose, release: streamRelease)
  result = mixerCreateStream(m, ops, s, info, mode, sound)
  if result != resOk:
    streamRelease(s)

proc vorbisDecode*(data: pointer, size: int, channels, rate: var int32, frames: var int): ptr UncheckedArray[int16] =
  var c, r: cint
  var output: ptr UncheckedArray[int16]
  let count = stb_vorbis_decode_memory(data, cint(size), addr c, addr r, addr output)
  if count <= 0:
    return nil
  channels = int32(c)
  rate = int32(r)
  frames = int(count)
  output

{.pop.}
