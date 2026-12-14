import api

proc superFastHash(T: typedesc[RakNet], a0: cstring, a1: int32): uint32 {.impl: "raknetsuperfasthash_superFastHash".} =
  let data = cast[ptr UncheckedArray[uint8]](a0)
  var length = a1
  var hash = uint32(a1)
  var offset = 0
  if length >= 0x10000:
    let rest = length - 0x10000
    offset = int((cast[uint32](rest) and 0xffff0000'u32) + 0x10000)
    var chunkAt = 0
    while true:

      hash = if a0.isNil: 0'u32 else: sfhChunk(cast[ptr UncheckedArray[uint8]](addr data[chunkAt]), hash)
      length -= 0x10000
      chunkAt += 0x10000
      if length <= 0xffff:
        break
    length = rest - int32(cast[uint32](rest) and 0xffff0000'u32)
  if length > 0:
    hash = sfhIncremental(cast[ptr UncheckedArray[uint8]](addr data[offset]), length, hash)
  hash

proc superFastHashIncremental(T: typedesc[RakNet], a0: cstring, a1: int32, a2: uint32): uint32 {.impl: "raknetsuperfasthash_superFastHashIncremental".} =
  sfhIncremental(cast[ptr UncheckedArray[uint8]](a0), a1, a2)

proc superFastHashFile(T: typedesc[RakNet], a0: cstring): uint32 {.impl: "raknetsuperfasthash_superFastHashFile".} =
  let file = stdioFopen($a0, "rb")
  if file.isNil:
    return 0
  let hash = RakNet.superFastHashFilePtr(file)
  discard stdioFclose(file)
  hash

proc superFastHashFilePtr(T: typedesc[RakNet], a0: ptr SFILE): uint32 {.impl: "raknetsuperfasthash_superFastHashFilePtr".} =
  var buffer: array[0x10000, uint8]
  discard stdioFseek(a0, 0, 2)
  var size = stdioFtell(a0)
  discard stdioFseek(a0, 0, 0)
  var hash = uint32(size)
  var left = size
  if size >= 0x10000:
    while true:
      discard stdioFread(addr buffer[0], 0x10000, 1, a0)
      hash = sfhChunk(cast[ptr UncheckedArray[uint8]](addr buffer[0]), hash)
      left -= 0x10000
      if left <= 0xffff:
        break
    size = int32(uint32(size) and 0xffff'u32)
  if size > 0:
    discard stdioFread(addr buffer[0], uint32(size), 1, a0)
    hash = sfhIncremental(cast[ptr UncheckedArray[uint8]](addr buffer[0]), size, hash)
  hash
