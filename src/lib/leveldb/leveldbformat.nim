import api

proc readBlock(T: typedesc[Leveldb], a0: LeveldbRandomAccessFile, a1: LeveldbOptions, a2: LeveldbReadOptions, a3: LeveldbBlockHandle, a4: ptr LeveldbBlockContents): LevelDbStatus {.impl: "leveldbformat_readBlock".} =
  a4[] = LeveldbBlockContents()

  let n = uint32(a3.size and 0xffffffff'u64)
  let buf = cast[LeveldbBuf](alloc(int(n + 5)))
  var contents: LeveldbSlice
  let s = a0.read(a3.offset, n + 5, addr contents, cast[ptr char](buf))
  if s.failed:
    dealloc(buf)
    return s
  if contents.size != n + 5:
    dealloc(buf)
    return ldbMakeStatus(ldbStatusCorruption, "truncated block read")

  let data = contents.data
  if a2.verifyChecksums:
    let masked = ldbDecodeFixed32(ldbAt(data, n + 1))
    let rot = masked - 0xa282ead8'u32
    let crc = (rot shr 17) or (rot shl 15)
    let actual = LeveldbCrc32c.extend(0, data, n + 1)
    if actual != crc:
      dealloc(buf)
      return ldbMakeStatus(ldbStatusCorruption, "block checksum mismatch")
  let compressionId = data[n]
  if compressionId == 0:
    if data != buf:

      dealloc(buf)
      a4[].data = LeveldbSlice(data: data, size: n)
      a4[].heapAllocated = false
      a4[].cachable = false
    else:
      a4[].data = LeveldbSlice(data: buf, size: n)
      a4[].heapAllocated = true
      a4[].cachable = true
  else:

    var compressor: LeveldbCompressor = nil
    for i in 0 ..< 256:
      let c = a1.compressors[i]
      if c == nil or int32(c.uniqueCompressionID) == int32(compressionId):
        compressor = c
        break
    var buffer = ""
    if compressor == nil or not compressor.decompress(cast[cstring](data), n, buffer):
      dealloc(buf)
      return ldbMakeStatus(ldbStatusCorruption, "corrupted compressed block contents")
    let ubuf = cast[LeveldbBuf](alloc(buffer.len))
    if buffer.len != 0:
      copyMem(ubuf, addr buffer[0], buffer.len)
    dealloc(buf)
    a4[].data = LeveldbSlice(data: ubuf, size: uint32(buffer.len))
    a4[].heapAllocated = true
    a4[].cachable = true
  LevelDbStatus()
