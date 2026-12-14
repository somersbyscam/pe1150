{.push stackTrace: off, raises: [].}

type
  SampleCodec* = enum
    scNone, scPcm8, scPcm16, scPcm24, scPcm32, scPcmFloat, scFadpcm, scStream

  SampleInfo* = object
    codec*: SampleCodec
    channels*: int32
    rate*: int32
    frames*: int32
    hasLoop*: bool
    loopStart*: int32
    loopEnd*: int32
    dataOffset*: int32
    dataSize*: int32

  Bytes* = ptr UncheckedArray[byte]

const
  fadpcmBlockBytes* = 0x8c
  fadpcmBlockFrames* = 256
  fsbMaxChannels* = 2

func u16(p: Bytes, at: int): uint32 {.inline.} =
  uint32(p[at]) or (uint32(p[at + 1]) shl 8)

func u32(p: Bytes, at: int): uint32 {.inline.} =
  uint32(p[at]) or (uint32(p[at + 1]) shl 8) or (uint32(p[at + 2]) shl 16) or (uint32(p[at + 3]) shl 24)

func isFsb5*(data: Bytes, len: int): bool =
  len >= 60 and data[0] == byte('F') and data[1] == byte('S') and data[2] == byte('B') and data[3] == byte('5')

func isWave*(data: Bytes, len: int): bool =
  len >= 12 and data[0] == byte('R') and data[1] == byte('I') and data[2] == byte('F') and data[3] == byte('F') and
    data[8] == byte('W') and data[9] == byte('A') and data[10] == byte('V') and data[11] == byte('E')

func isOgg*(data: Bytes, len: int): bool =
  len >= 4 and data[0] == byte('O') and data[1] == byte('g') and data[2] == byte('g') and data[3] == byte('S')

func fsbRate(index: uint32): int32 =
  case index
  of 0: 4000
  of 1: 8000
  of 2: 11000
  of 3: 11025
  of 4: 16000
  of 5: 22050
  of 6: 24000
  of 7: 32000
  of 8: 44100
  of 9: 48000
  of 10: 96000
  else: 0

func fsbCodec(mode: uint32): SampleCodec =
  case mode
  of 1: scPcm8
  of 2: scPcm16
  of 3: scPcm24
  of 4: scPcm32
  of 5: scPcmFloat
  of 16: scFadpcm
  else: scNone

func frameBytes*(info: SampleInfo): int32 =
  case info.codec
  of scPcm8: info.channels
  of scPcm16: info.channels * 2
  of scPcm24: info.channels * 3
  of scPcm32, scPcmFloat: info.channels * 4
  else: 0

func neededBytes(info: SampleInfo): int64 =
  if info.codec == scFadpcm:
    int64((info.frames + fadpcmBlockFrames - 1) div fadpcmBlockFrames) * fadpcmBlockBytes * info.channels
  else:
    int64(info.frames) * info.frameBytes

func fsbParse*(data: Bytes, len: int, samples: var openArray[SampleInfo]): int =
  if not isFsb5(data, len):
    return -1
  let version = u32(data, 4)
  let count = int(u32(data, 8))
  let headersSize = int(u32(data, 12))
  let namesSize = int(u32(data, 16))
  let dataSize = int(u32(data, 20))
  let codec = fsbCodec(u32(data, 24))
  let base = if version == 0: 64 else: 60
  if version > 1 or count <= 0 or headersSize < 0 or namesSize < 0 or dataSize < 0:
    return -3
  let dataStart = base + headersSize + namesSize
  if dataStart > len or dataStart + dataSize > len:
    return -3
  if codec == scNone:
    return -2
  var at = base
  var index = 0
  while index < count:
    if at + 8 > base + headersSize:
      return -3
    let low = u32(data, at)
    let high = u32(data, at + 4)
    var info = SampleInfo(codec: codec)
    info.rate = fsbRate((low shr 1) and 15)
    info.channels = (case (low shr 5) and 3
      of 0: 1'i32
      of 1: 2'i32
      of 2: 6'i32
      else: 8'i32)
    let offset = (int64((low shr 7) and 0x1ffffff) or (int64(high and 3) shl 25)) shl 5
    info.frames = int32(high shr 2)
    var more = (low and 1) != 0
    at += 8
    while more:
      if at + 4 > base + headersSize:
        return -3
      let head = u32(data, at)
      more = (head and 1) != 0
      let size = int((head shr 1) and 0xffffff)
      let kind = head shr 25
      at += 4
      if at + size > base + headersSize:
        return -3
      if kind == 1 and size >= 1:
        info.channels = int32(data[at])
      elif kind == 2 and size >= 4:
        info.rate = int32(u32(data, at))
      elif kind == 3 and size >= 8:
        info.hasLoop = true
        info.loopStart = int32(u32(data, at))
        info.loopEnd = int32(u32(data, at + 4))
      at += size
    if info.channels < 1 or info.channels > fsbMaxChannels or info.rate <= 0 or info.frames < 0:
      return -2
    if offset > int64(dataSize):
      return -3
    info.dataOffset = int32(int64(dataStart) + offset)
    info.dataSize = int32(int64(dataSize) - offset)
    if info.neededBytes > int64(info.dataSize):
      return -3
    if info.hasLoop and (info.loopStart < 0 or info.loopEnd < info.loopStart or info.loopEnd >= info.frames):
      info.hasLoop = false
    if index < samples.len:
      samples[index] = info
    inc index
  count

func waveParse*(data: Bytes, len: int, info: var SampleInfo): int =
  if not isWave(data, len):
    return -1
  var at = 12
  var format = 0'u32
  var bits = 0'u32
  var seen = false
  while at + 8 <= len:
    let size = int(u32(data, at + 4))
    let body = at + 8
    if size < 0 or body + size > len:

      if not (data[at] == byte('d') and data[at + 1] == byte('a') and data[at + 2] == byte('t') and data[at + 3] == byte('a')):
        return -3
    if data[at] == byte('f') and data[at + 1] == byte('m') and data[at + 2] == byte('t') and data[at + 3] == byte(' '):
      if size < 16:
        return -3
      format = u16(data, body)
      info.channels = int32(u16(data, body + 2))
      info.rate = int32(u32(data, body + 4))
      bits = u16(data, body + 14)
      if format == 0xfffe and size >= 26:
        format = u16(data, body + 24)
      seen = true
    elif data[at] == byte('d') and data[at + 1] == byte('a') and data[at + 2] == byte('t') and data[at + 3] == byte('a'):
      if not seen:
        return -3
      info.codec = (if format == 1 and bits == 8: scPcm8
        elif format == 1 and bits == 16: scPcm16
        elif format == 1 and bits == 24: scPcm24
        elif format == 1 and bits == 32: scPcm32
        elif format == 3 and bits == 32: scPcmFloat
        else: scNone)
      if info.codec == scNone or info.channels < 1 or info.channels > fsbMaxChannels or info.rate <= 0:
        return -2
      let room = min(size, len - body)
      info.dataOffset = int32(body)
      info.dataSize = int32(room)
      info.frames = int32(room div int(info.frameBytes))
      info.hasLoop = false
      return 1
    at = body + size + (size and 1)
  -3

func clamp16(v: int32): int32 {.inline.} =
  if v > 32767: 32767 elif v < -32768: -32768 else: v

const fadpcmCoefs: array[8, array[2, int32]] = [[0'i32, 0], [60'i32, 0], [122'i32, 60], [115'i32, 52], [98'i32, 55], [0'i32, 0], [0'i32, 0], [0'i32, 0]]

func fadpcmHistory*(src: Bytes): tuple[first, second: int32] {.inline.} =
  (int32(cast[int16](uint16(u16(src, 8)))), int32(cast[int16](uint16(u16(src, 10)))))

func fadpcmDecodeBlock*(src: Bytes, dst: ptr UncheckedArray[int16]) =
  let coefs = u32(src, 0)
  let shifts = u32(src, 4)
  var (hist1, hist2) = fadpcmHistory(src)
  var written = 0
  for run in 0 ..< 8:
    let index = int((coefs shr (run * 4)) and 15) mod 7
    let shift = 22 - int32((shifts shr (run * 4)) and 15)
    let coef1 = fadpcmCoefs[index][0]
    let coef2 = fadpcmCoefs[index][1]
    for word in 0 ..< 4:
      let nibbles = u32(src, 12 + 16 * run + 4 * word)
      for k in 0 ..< 8:

        var sample = ashr(cast[int32](((nibbles shr (k * 4)) and 15) shl 28), shift)
        sample = ashr(sample - hist2 * coef2 + hist1 * coef1, 6)
        sample = clamp16(sample)
        dst[written] = int16(sample)
        inc written
        hist2 = hist1
        hist1 = sample

func pcmRead*(info: SampleInfo, data: Bytes, frame: int, count: int, dst: ptr UncheckedArray[float32]) =
  let channels = int(info.channels)
  let total = count * channels
  case info.codec
  of scPcm8:
    let at = frame * channels
    for i in 0 ..< total:
      dst[i] = (float32(data[at + i]) - 128'f32) * (1'f32 / 128'f32)
  of scPcm16:
    let at = frame * channels * 2
    for i in 0 ..< total:
      dst[i] = float32(cast[int16](uint16(u16(data, at + i * 2)))) * (1'f32 / 32768'f32)
  of scPcm24:
    let at = frame * channels * 3
    for i in 0 ..< total:
      let raw = uint32(data[at + i * 3]) or (uint32(data[at + i * 3 + 1]) shl 8) or (uint32(data[at + i * 3 + 2]) shl 16)
      dst[i] = float32(ashr(cast[int32](raw shl 8), 8)) * (1'f32 / 8388608'f32)
  of scPcm32:
    let at = frame * channels * 4
    for i in 0 ..< total:
      dst[i] = float32(float64(cast[int32](u32(data, at + i * 4))) * (1.0 / 2147483648.0))
  of scPcmFloat:
    let at = frame * channels * 4
    for i in 0 ..< total:
      dst[i] = cast[float32](u32(data, at + i * 4))
  else:
    for i in 0 ..< total:
      dst[i] = 0'f32

{.pop.}
