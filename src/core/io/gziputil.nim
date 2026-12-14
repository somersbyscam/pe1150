import api

proc resizeZero(s: var string, size: int) =
  let old = s.len
  s.setLen(size)
  for i in old ..< size:
    s[i] = '\0'

proc decompress(T: typedesc[GzipUtil], data: string, dest: var string): bool {.impl: "gziputil_decompress".} =
  var capacity = uint32(data.len)
  if capacity == 0:
    dest = data
    return true
  dest.resizeZero(int(capacity))
  var strm: ZStream
  strm.nextIn = unsafeAddr data[0]
  strm.availIn = capacity
  strm.totalOut = 0
  strm.zalloc = nil
  strm.zfree = nil
  if zlibInflateInit2(strm, 0x1f) != 0:
    return false
  let step = capacity shr 1
  while true:
    if capacity <= strm.totalOut:
      capacity = capacity + step
      dest.resizeZero(int(capacity))
    strm.availOut = capacity - strm.totalOut
    strm.nextOut = cast[pointer](cast[uint](addr dest[0]) + uint(strm.totalOut))
    if zlibInflate(strm, 2) != 0:
      break
  dest.resizeZero(int(strm.totalOut))
  zlibInflateEnd(strm) == 0

proc compress(T: typedesc[GzipUtil], data: string, dest: var string): bool {.impl: "gziputil_compress".} =
  if data.len == 0:
    dest = data
    return true

  let tenth = cast[float32](0x3dcccccd'u32)
  var capacity = cast[uint32](ftoi64(float32(uint32(data.len)) * tenth)) and 0xfffffffc'u32
  dest.resizeZero(int(capacity))
  var strm: ZStream
  strm.nextIn = unsafeAddr data[0]
  strm.availIn = uint32(data.len)
  strm.totalOut = 0
  strm.zalloc = nil
  strm.zfree = nil
  if zlibDeflateInit2(strm, -1, 8, 0x1f, 8, 0) != 0:
    return false
  while true:
    if capacity <= strm.totalOut:
      capacity = capacity + 4
      dest.resizeZero(int(capacity))
    strm.availOut = capacity - strm.totalOut
    strm.nextOut = cast[pointer](cast[uint](addr dest[0]) + uint(strm.totalOut))
    if zlibDeflate(strm, 4) != 0:
      break
  zlibDeflateEnd(strm) == 0

proc decompressNBTFromAssets(T: typedesc[GzipUtil], path: string, dest: var string): bool {.impl: "gziputil_decompressNBTFromAssets".} =
  let data = AppPlatform.singleton().readAssetFile(path)
  if data.len == 0:
    return false
  GzipUtil.decompress(data, dest)

proc compressNBT(T: typedesc[GzipUtil], path: string, data: string): bool {.impl: "gziputil_compressNBT".} =
  var packed = ""
  if not GzipUtil.compress(data, packed):
    return false
  let file = stdioFopen(path, "wb")
  if file == nil:
    return false
  discard stdioFwrite(if packed.len > 0: addr packed[0] else: nil, 1, uint32(packed.len), file)
  discard stdioFclose(file)
  true
