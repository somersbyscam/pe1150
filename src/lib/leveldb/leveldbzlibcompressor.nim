import api
from workbuffers import takeZlibBuffer, returnZlibBuffer

proc compressImpl(self: LeveldbZlibCompressor, input: cstring, length: uint32, output: var string) {.impl: "leveldbzlibcompressor_compressImpl".} =
  const bufSize = 0x20000'u32
  var temp = takeZlibBuffer(int(bufSize))
  defer: returnZlibBuffer(move(temp))

  discard zlibCompressBound(length)
  var strm: ZStream
  strm.zalloc = nil
  strm.zfree = nil
  strm.nextIn = cast[pointer](input)
  strm.availIn = length
  strm.nextOut = addr temp[0]
  strm.availOut = bufSize
  discard zlibDeflateInit(strm, self.compressionLevel)
  while strm.availIn != 0:
    discard zlibDeflate(strm, 0)
    if strm.availOut == 0:
      let old = output.len
      output.setLen(old + int(bufSize))
      copyMem(addr output[old], addr temp[0], int(bufSize))
      strm.nextOut = addr temp[0]
      strm.availOut = bufSize
  var deflateRes = 0'i32
  while deflateRes == 0:
    if strm.availOut == 0:
      let old = output.len
      output.setLen(old + int(bufSize))
      copyMem(addr output[old], addr temp[0], int(bufSize))
      strm.nextOut = addr temp[0]
      strm.availOut = bufSize
    deflateRes = zlibDeflate(strm, 4)
  let rest = int(bufSize - strm.availOut)
  if rest != 0:
    let old = output.len
    output.setLen(old + rest)
    copyMem(addr output[old], addr temp[0], rest)
  discard zlibDeflateEnd(strm)

proc inflate(T: typedesc[LeveldbZlibCompressor], input: cstring, length: uint32, output: var string): int32 {.impl: "leveldbzlibcompressor_inflate".} =
  const chunk = 0x10000'u32
  var outBuf = takeZlibBuffer(int(chunk))
  defer: returnZlibBuffer(move(outBuf))
  var strm: ZStream
  strm.zalloc = nil
  strm.zfree = nil
  strm.opaque = nil
  strm.availIn = length
  strm.nextIn = cast[pointer](input)
  var ret = zlibInflateInit(strm)
  if ret != 0:
    return ret
  while true:
    strm.availOut = chunk
    strm.nextOut = addr outBuf[0]
    ret = zlibInflate(strm, 0)
    if ret == 2:
      ret = -3
    if ret < 0:
      discard zlibInflateEnd(strm)
      return ret
    let have = int(chunk - strm.availOut)
    if have != 0:
      let old = output.len
      output.setLen(old + have)
      copyMem(addr output[old], addr outBuf[0], have)
    if not (ret != 1 or strm.availOut == 0):
      break
  discard zlibInflateEnd(strm)
  0

proc decompress(self: LeveldbZlibCompressor, input: cstring, length: uint32, output: var string): bool {.impl: "leveldbzlibcompressor_decompress".} =
  LeveldbZlibCompressor.inflate(input, length, output) == 0

proc destruct(self: LeveldbZlibCompressor) {.impl: "leveldbzlibcompressor_destruct".} = discard
