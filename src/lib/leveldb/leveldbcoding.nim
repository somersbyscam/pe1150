import api

proc encodeFixed32(T: typedesc[Leveldb], a0: LeveldbBuf, a1: uint32) {.impl: "leveldbcoding_encodeFixed32".} =
  var v = a1
  copyMem(a0, addr v, 4)

proc encodeFixed64(T: typedesc[Leveldb], a0: LeveldbBuf, a1: uint64) {.impl: "leveldbcoding_encodeFixed64".} =
  var v = a1
  copyMem(a0, addr v, 8)

proc putFixed32(T: typedesc[Leveldb], a0: ptr string, a1: uint32) {.impl: "leveldbcoding_putFixed32".} =
  var v = a1
  ldbAppend(a0, addr v, 4)

proc putFixed64(T: typedesc[Leveldb], a0: ptr string, a1: uint64) {.impl: "leveldbcoding_putFixed64".} =
  var v = a1
  ldbAppend(a0, addr v, 8)

proc encodeVarint32(T: typedesc[Leveldb], a0: LeveldbBuf, a1: uint32): LeveldbBuf {.impl: "leveldbcoding_encodeVarint32".} =
  var i = 0
  let v = a1
  if v < (1'u32 shl 7):
    a0[i] = byte(v)
    inc i
  elif v < (1'u32 shl 14):
    a0[i] = byte((v or 128) and 0xff)
    a0[i + 1] = byte(v shr 7)
    i += 2
  elif v < (1'u32 shl 21):
    a0[i] = byte((v or 128) and 0xff)
    a0[i + 1] = byte(((v shr 7) or 128) and 0xff)
    a0[i + 2] = byte(v shr 14)
    i += 3
  elif v < (1'u32 shl 28):
    a0[i] = byte((v or 128) and 0xff)
    a0[i + 1] = byte(((v shr 7) or 128) and 0xff)
    a0[i + 2] = byte(((v shr 14) or 128) and 0xff)
    a0[i + 3] = byte(v shr 21)
    i += 4
  else:
    a0[i] = byte((v or 128) and 0xff)
    a0[i + 1] = byte(((v shr 7) or 128) and 0xff)
    a0[i + 2] = byte(((v shr 14) or 128) and 0xff)
    a0[i + 3] = byte(((v shr 21) or 128) and 0xff)
    a0[i + 4] = byte(v shr 28)
    i += 5
  ldbAt(a0, uint32(i))

proc putVarint32(T: typedesc[Leveldb], a0: ptr string, a1: uint32) {.impl: "leveldbcoding_putVarint32".} =
  var buf: array[5, byte]
  let p = Leveldb.encodeVarint32(cast[LeveldbBuf](addr buf[0]), a1)
  ldbAppend(a0, addr buf[0], uint32(ldbDiff(p, cast[LeveldbBuf](addr buf[0]))))

proc encodeVarint64(T: typedesc[Leveldb], a0: LeveldbBuf, a1: uint64): LeveldbBuf {.impl: "leveldbcoding_encodeVarint64".} =
  var v = a1
  var i = 0
  while v >= 128:
    a0[i] = byte((v and 127) or 128)
    inc i
    v = v shr 7
  a0[i] = byte(v)
  inc i
  ldbAt(a0, uint32(i))

proc putVarint64(T: typedesc[Leveldb], a0: ptr string, a1: uint64) {.impl: "leveldbcoding_putVarint64".} =
  var buf: array[10, byte]
  let p = Leveldb.encodeVarint64(cast[LeveldbBuf](addr buf[0]), a1)
  ldbAppend(a0, addr buf[0], uint32(ldbDiff(p, cast[LeveldbBuf](addr buf[0]))))

proc putLengthPrefixedSlice(T: typedesc[Leveldb], a0: ptr string, a1: LeveldbSlice) {.impl: "leveldbcoding_putLengthPrefixedSlice".} =
  Leveldb.putVarint32(a0, a1.size)
  ldbAppend(a0, a1.data, a1.size)

proc varintLength(T: typedesc[Leveldb], a0: uint64): int32 {.impl: "leveldbcoding_varintLength".} =
  var v = a0
  result = 1
  while v >= 128:
    v = v shr 7
    inc result

proc getVarint32PtrFallback(T: typedesc[Leveldb], a0: LeveldbBuf, a1: LeveldbBuf, a2: ptr uint32): LeveldbBuf {.impl: "leveldbcoding_getVarint32PtrFallback".} =
  var p = a0
  var res = 0'u32
  var shift = 0'u32
  while shift <= 28 and ldbLess(p, a1):
    let b = uint32(p[0])
    p = ldbAt(p, 1)
    if (b and 128) != 0:
      res = res or ((b and 127) shl shift)
    else:
      res = res or (b shl shift)
      a2[] = res
      return p
    shift += 7
  nil

proc getVarint32(T: typedesc[Leveldb], a0: ptr LeveldbSlice, a1: ptr uint32): bool {.impl: "leveldbcoding_getVarint32".} =
  let p = a0[].data
  let limit = ldbAt(p, a0[].size)
  var q: LeveldbBuf = nil

  if ldbLess(p, limit) and (p[0] and 128) == 0:
    a1[] = uint32(p[0])
    q = ldbAt(p, 1)
  else:
    q = Leveldb.getVarint32PtrFallback(p, limit, a1)
  if q == nil:
    return false
  a0[] = LeveldbSlice(data: q, size: uint32(ldbDiff(limit, q)))
  true

proc getVarint64Ptr(T: typedesc[Leveldb], a0: LeveldbBuf, a1: LeveldbBuf, a2: ptr uint64): LeveldbBuf {.impl: "leveldbcoding_getVarint64Ptr".} =
  var p = a0
  var res = 0'u64
  var shift = 0'u32
  while shift <= 63 and ldbLess(p, a1):
    let b = uint64(p[0])
    p = ldbAt(p, 1)
    if (b and 128) != 0:
      res = res or ((b and 127) shl shift)
    else:
      res = res or (b shl shift)
      a2[] = res
      return p
    shift += 7
  nil

proc getVarint64(T: typedesc[Leveldb], a0: ptr LeveldbSlice, a1: ptr uint64): bool {.impl: "leveldbcoding_getVarint64".} =
  let p = a0[].data
  let limit = ldbAt(p, a0[].size)
  let q = Leveldb.getVarint64Ptr(p, limit, a1)
  if q == nil:
    return false
  a0[] = LeveldbSlice(data: q, size: uint32(ldbDiff(limit, q)))
  true

proc getLengthPrefixedSlice(T: typedesc[Leveldb], a0: LeveldbBuf, a1: LeveldbBuf, a2: ptr LeveldbSlice): LeveldbBuf {.impl: "leveldbcoding_getLengthPrefixedSlice".} =
  var len = 0'u32
  var p: LeveldbBuf = nil
  if ldbLess(a0, a1) and (a0[0] and 128) == 0:
    len = uint32(a0[0])
    p = ldbAt(a0, 1)
  else:
    p = Leveldb.getVarint32PtrFallback(a0, a1, addr len)
  if p == nil:
    return nil
  if ldbLess(a1, ldbAt(p, len)):
    return nil
  a2[] = LeveldbSlice(data: p, size: len)
  ldbAt(p, len)

proc getLengthPrefixedSlice(T: typedesc[Leveldb], a0: ptr LeveldbSlice, a1: ptr LeveldbSlice): bool {.impl: "leveldbcoding_getLengthPrefixedSliceV2".} =
  var len = 0'u32
  if Leveldb.getVarint32(a0, addr len) and a0[].size >= len:
    a1[] = LeveldbSlice(data: a0[].data, size: len)
    ldbRemovePrefix(a0[], len)
    return true
  false
